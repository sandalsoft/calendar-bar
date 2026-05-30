import XCTest
@testable import CalBar

final class StatusItemModelTests: XCTestCase {
    func testNextEventSkipsIneligibleEvents() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000)
        let visible = Set(["visible"])
        let events = [
            event("All Day", offset: 100, isAllDay: true, status: .normal, calendarID: "visible"),
            event("Declined", offset: 200, isAllDay: false, status: .declined, calendarID: "visible"),
            event("Hidden", offset: 300, isAllDay: false, status: .normal, calendarID: "hidden"),
            event("Tomorrow", offset: 86_400, isAllDay: false, status: .normal, calendarID: "visible"),
            event("Winner", offset: 400, isAllDay: false, status: .normal, calendarID: "visible")
        ]

        let next = StatusItemModel.nextEvent(in: events, now: now, visibleCalendarIDs: visible)

        XCTAssertEqual(next?.title, "Winner")
    }

    func testNextEventIgnoresFutureEventsAfterCurrentDay() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000)
        let visible = Set(["visible"])
        let events = [
            event("Tomorrow", offset: 86_400, isAllDay: false, status: .normal, calendarID: "visible")
        ]

        let next = StatusItemModel.nextEvent(in: events, now: now, visibleCalendarIDs: visible)

        XCTAssertNil(next)
    }

    func testTitleTruncation() {
        let item = event("Orthodontist Appointment", offset: 100, isAllDay: false, status: .normal, calendarID: "visible")

        XCTAssertEqual(StatusItemModel.truncatedTitle(for: item, maxLength: 8), "Orthodo…")
        XCTAssertEqual(StatusItemModel.truncatedTitle("Free time", maxLength: 5), "Free…")
        XCTAssertNil(StatusItemModel.truncatedTitle(for: item, maxLength: 0))
    }

    func testNoMoreEventsTitles() {
        XCTAssertEqual(StatusItemModel.noMoreEventsTitles.count, 10)
        XCTAssertTrue(StatusItemModel.noMoreEventsTitles.contains(StatusItemModel.noMoreEventsTitle()))
    }

    private func event(
        _ title: String,
        offset: TimeInterval,
        isAllDay: Bool,
        status: EventDisplayStatus,
        calendarID: String
    ) -> CalendarEvent {
        let start = Date(timeIntervalSinceReferenceDate: 1_000 + offset)
        return CalendarEvent(
            id: title,
            title: title,
            calendarID: calendarID,
            calendarName: "Calendar",
            calendarColorHex: "#AA33AA",
            startDate: start,
            endDate: start.addingTimeInterval(1_800),
            isAllDay: isAllDay,
            location: nil,
            notesHTML: nil,
            displayStatus: status
        )
    }
}
