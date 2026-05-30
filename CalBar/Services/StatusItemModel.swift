import Foundation

enum StatusItemModel {
    static let noMoreEventsTitles = [
        "You've got nothing",
        "Free time",
        "No plan",
        "Nothing else today",
        "No more plans",
        "Calendar's clear",
        "You're off the hook",
        "Open stretch",
        "All clear today",
        "The day is yours"
    ]

    static func nextEvent(
        in events: [CalendarEvent],
        now: Date,
        visibleCalendarIDs: Set<String>,
        calendar: Calendar = .current
    ) -> CalendarEvent? {
        events
            .filter { event in
                event.isTimed &&
                    event.startDate >= now &&
                    calendar.isDate(event.startDate, inSameDayAs: now) &&
                    event.displayStatus != .declined &&
                    visibleCalendarIDs.contains(event.calendarID)
            }
            .sortedForDisplay()
            .first
    }

    static func noMoreEventsTitle() -> String {
        noMoreEventsTitles.randomElement() ?? "Free time"
    }

    static func truncatedTitle(for event: CalendarEvent?, maxLength: Int) -> String? {
        truncatedTitle(event?.title, maxLength: maxLength)
    }

    static func truncatedTitle(_ title: String?, maxLength: Int) -> String? {
        guard let title, maxLength > 0 else {
            return nil
        }
        if title.count <= maxLength {
            return title
        }
        let end = title.index(title.startIndex, offsetBy: max(0, maxLength - 1))
        return String(title[..<end]) + "…"
    }
}
