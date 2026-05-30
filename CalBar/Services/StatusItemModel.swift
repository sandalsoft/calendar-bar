import Foundation

enum StatusItemModel {
    static func nextEvent(
        in events: [CalendarEvent],
        now: Date,
        visibleCalendarIDs: Set<String>
    ) -> CalendarEvent? {
        events
            .filter { event in
                event.isTimed &&
                    event.startDate >= now &&
                    event.displayStatus != .declined &&
                    visibleCalendarIDs.contains(event.calendarID)
            }
            .sortedForDisplay()
            .first
    }

    static func truncatedTitle(for event: CalendarEvent?, maxLength: Int) -> String? {
        guard let title = event?.title, maxLength > 0 else {
            return nil
        }
        if title.count <= maxLength {
            return title
        }
        let end = title.index(title.startIndex, offsetBy: max(0, maxLength - 1))
        return String(title[..<end]) + "…"
    }
}
