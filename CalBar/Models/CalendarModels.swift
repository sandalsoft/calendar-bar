import Foundation

enum CalendarVisibilityMode: String, Codable, CaseIterable {
    case allCalendars
    case customSelection
}

struct CalendarIdentity: Codable, Hashable, Sendable {
    var calendarIdentifier: String
    var sourceTitle: String
    var sourceType: String
    var calendarTitle: String
    var calendarType: String
    var colorHex: String
}

struct CalendarDisplay: Identifiable, Hashable, Sendable {
    var id: String { identity.calendarIdentifier }

    var identity: CalendarIdentity
    var title: String
    var sourceTitle: String
    var colorHex: String
}

enum CalendarAuthorizationState: Equatable, Sendable {
    case notDetermined
    case fullAccess
    case writeOnly
    case denied
    case restricted
    case unknown

    var isUsable: Bool {
        self == .fullAccess
    }

    var label: String {
        switch self {
        case .notDetermined:
            return "Calendar access needed"
        case .fullAccess:
            return "Calendar access granted"
        case .writeOnly:
            return "Read access needed"
        case .denied:
            return "Calendar access denied"
        case .restricted:
            return "Calendar access restricted"
        case .unknown:
            return "Calendar access unavailable"
        }
    }
}

enum EventDisplayStatus: String, Codable, Sendable {
    case normal
    case tentative
    case declined
}

struct CalendarEvent: Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    var calendarID: String
    var calendarName: String
    var calendarColorHex: String
    var startDate: Date
    var endDate: Date
    var isAllDay: Bool
    var location: String?
    var notesHTML: String?
    var displayStatus: EventDisplayStatus

    var isTimed: Bool {
        !isAllDay
    }
}

enum CalendarIdentityMatcher {
    static func match(
        stored: CalendarIdentity,
        available: [CalendarDisplay]
    ) -> CalendarDisplay? {
        if let exact = available.first(where: { $0.identity.calendarIdentifier == stored.calendarIdentifier }) {
            return exact
        }

        return available.min { lhs, rhs in
            score(stored: stored, candidate: lhs.identity) < score(stored: stored, candidate: rhs.identity)
        }.flatMap { candidate in
            score(stored: stored, candidate: candidate.identity) <= 2 ? candidate : nil
        }
    }

    private static func score(stored: CalendarIdentity, candidate: CalendarIdentity) -> Int {
        var misses = 0
        if stored.sourceTitle != candidate.sourceTitle { misses += 1 }
        if stored.sourceType != candidate.sourceType { misses += 1 }
        if stored.calendarTitle != candidate.calendarTitle { misses += 1 }
        if stored.calendarType != candidate.calendarType { misses += 1 }
        if stored.colorHex.lowercased() != candidate.colorHex.lowercased() { misses += 1 }
        return misses
    }
}
