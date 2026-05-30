import AppKit
import EventKit
import Foundation

@MainActor
final class CalendarStore {
    var onStoreChanged: (() -> Void)?

    private let eventStore = EKEventStore()
    private var calendarCache: [CalendarDisplay]?
    private var eventCache: [String: [CalendarEvent]] = [:]
    private var observer: NSObjectProtocol?

    init() {
        observer = NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged,
            object: eventStore,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.invalidateCaches()
                self?.onStoreChanged?()
            }
        }
    }

    func authorizationState() -> CalendarAuthorizationState {
        Self.mapAuthorization(EKEventStore.authorizationStatus(for: .event))
    }

    func requestAccessIfNeeded() async -> CalendarAuthorizationState {
        let current = authorizationState()
        guard current == .notDetermined else { return current }

        return await withCheckedContinuation { continuation in
            eventStore.requestFullAccessToEvents { _, _ in
                Task { @MainActor in
                    continuation.resume(returning: self.authorizationState())
                }
            }
        }
    }

    func loadCalendars() -> [CalendarDisplay] {
        if let calendarCache {
            return calendarCache
        }

        let calendars = eventStore.calendars(for: .event)
            .map(Self.calendarDisplay(from:))
            .sorted {
                if $0.sourceTitle == $1.sourceTitle {
                    return $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
                }
                return $0.sourceTitle.localizedCaseInsensitiveCompare($1.sourceTitle) == .orderedAscending
            }

        calendarCache = calendars
        return calendars
    }

    func eventsForDay(_ day: Date, visibleCalendarIDs: Set<String>) -> [CalendarEvent] {
        let start = DateHelpers.startOfDay(containing: day)
        let end = DateHelpers.endOfDay(containing: day)
        return events(from: start, to: end, visibleCalendarIDs: visibleCalendarIDs)
    }

    func events(from startDate: Date, to endDate: Date, visibleCalendarIDs: Set<String>) -> [CalendarEvent] {
        let key = cacheKey(startDate: startDate, endDate: endDate, visibleCalendarIDs: visibleCalendarIDs)
        if let cached = eventCache[key] {
            return cached
        }

        let calendars = eventStore.calendars(for: .event)
            .filter { visibleCalendarIDs.contains($0.calendarIdentifier) }
        let predicate = eventStore.predicateForEvents(withStart: startDate, end: endDate, calendars: calendars)
        let events = eventStore.events(matching: predicate)
            .compactMap(Self.calendarEvent(from:))
            .filter { $0.endDate > startDate && $0.startDate < endDate }
            .sortedForDisplay()

        eventCache[key] = events
        return events
    }

    func invalidateCaches() {
        calendarCache = nil
        eventCache.removeAll()
    }

    private func cacheKey(startDate: Date, endDate: Date, visibleCalendarIDs: Set<String>) -> String {
        let ids = visibleCalendarIDs.sorted().joined(separator: ",")
        return "\(startDate.timeIntervalSinceReferenceDate)-\(endDate.timeIntervalSinceReferenceDate)-\(ids)"
    }

    private static func mapAuthorization(_ status: EKAuthorizationStatus) -> CalendarAuthorizationState {
        switch status {
        case .notDetermined:
            return .notDetermined
        case .restricted:
            return .restricted
        case .denied:
            return .denied
        case .fullAccess:
            return .fullAccess
        case .writeOnly:
            return .writeOnly
        @unknown default:
            return .unknown
        }
    }

    private static func calendarDisplay(from calendar: EKCalendar) -> CalendarDisplay {
        let color = NSColor(cgColor: calendar.cgColor) ?? .controlAccentColor
        let hex = color.hexString
        let identity = CalendarIdentity(
            calendarIdentifier: calendar.calendarIdentifier,
            sourceTitle: calendar.source.title,
            sourceType: String(describing: calendar.source.sourceType),
            calendarTitle: calendar.title,
            calendarType: String(describing: calendar.type),
            colorHex: hex
        )
        return CalendarDisplay(
            identity: identity,
            title: calendar.title,
            sourceTitle: calendar.source.title,
            colorHex: hex
        )
    }

    private static func calendarEvent(from event: EKEvent) -> CalendarEvent? {
        guard event.status != .canceled else { return nil }
        guard let startDate = event.startDate, let endDate = event.endDate else { return nil }
        let currentParticipant = event.attendees?.first(where: \.isCurrentUser)

        let status: EventDisplayStatus
        if currentParticipant?.participantStatus == .declined {
            status = .declined
        } else if event.status == .tentative ||
            currentParticipant?.participantStatus == .tentative ||
            (currentParticipant == nil && event.availability == .tentative) {
            status = .tentative
        } else {
            status = .normal
        }

        let color = NSColor(cgColor: event.calendar.cgColor) ?? .controlAccentColor
        let stableID = event.eventIdentifier ?? [
            event.calendar.calendarIdentifier,
            event.title ?? "Untitled",
            String(startDate.timeIntervalSinceReferenceDate)
        ].joined(separator: "-")

        return CalendarEvent(
            id: stableID,
            title: event.title?.isEmpty == false ? event.title : "Untitled",
            calendarID: event.calendar.calendarIdentifier,
            calendarName: event.calendar.title,
            calendarColorHex: color.hexString,
            startDate: startDate,
            endDate: endDate,
            isAllDay: event.isAllDay,
            location: event.location,
            notesHTML: event.notes,
            displayStatus: status
        )
    }
}

extension Array where Element == CalendarEvent {
    func sortedForDisplay() -> [CalendarEvent] {
        sorted {
            if $0.startDate != $1.startDate { return $0.startDate < $1.startDate }
            if $0.endDate != $1.endDate { return $0.endDate < $1.endDate }
            return $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
        }
    }
}

private extension NSColor {
    var hexString: String {
        let color = usingColorSpace(.sRGB) ?? self
        let red = Int((color.redComponent * 255).rounded())
        let green = Int((color.greenComponent * 255).rounded())
        let blue = Int((color.blueComponent * 255).rounded())
        return String(format: "#%02X%02X%02X", red, green, blue)
    }
}
