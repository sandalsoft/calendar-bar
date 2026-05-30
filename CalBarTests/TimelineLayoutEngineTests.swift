import XCTest
@testable import CalBar

final class TimelineLayoutEngineTests: XCTestCase {
    func testOverlapLanesAreAssignedDeterministically() {
        let day = fixedDate(year: 2026, month: 5, day: 30, hour: 0)
        let events = [
            event("A", start: fixedDate(year: 2026, month: 5, day: 30, hour: 10), end: fixedDate(year: 2026, month: 5, day: 30, hour: 11)),
            event("B", start: fixedDate(year: 2026, month: 5, day: 30, hour: 10, minute: 30), end: fixedDate(year: 2026, month: 5, day: 30, hour: 12)),
            event("C", start: fixedDate(year: 2026, month: 5, day: 30, hour: 12), end: fixedDate(year: 2026, month: 5, day: 30, hour: 13))
        ]

        let layouts = TimelineLayoutEngine(calendar: calendar, hourHeight: 100, availableWidth: 300).layout(events: events, for: day)

        XCTAssertEqual(layouts.count, 3)
        XCTAssertEqual(layouts[0].x, 0)
        XCTAssertGreaterThan(layouts[1].x, layouts[0].x)
        XCTAssertEqual(layouts[2].x, 0)
    }

    func testCrossMidnightEventsAreClippedToDisplayedDay() {
        let day = fixedDate(year: 2026, month: 5, day: 30, hour: 0)
        let late = event(
            "Late",
            start: fixedDate(year: 2026, month: 5, day: 29, hour: 23),
            end: fixedDate(year: 2026, month: 5, day: 30, hour: 1)
        )
        let layout = TimelineLayoutEngine(calendar: calendar, hourHeight: 80, availableWidth: 200)
            .layout(events: [late], for: day)
            .first

        XCTAssertEqual(layout?.y, 0)
        XCTAssertEqual(layout?.height, 80)
        XCTAssertEqual(layout?.continuesFromPreviousDay, true)
    }

    func testVeryShortEventsReceiveMinimumHeight() {
        let day = fixedDate(year: 2026, month: 5, day: 30, hour: 0)
        let short = event(
            "Short",
            start: fixedDate(year: 2026, month: 5, day: 30, hour: 9),
            end: fixedDate(year: 2026, month: 5, day: 30, hour: 9, minute: 5)
        )

        let layout = TimelineLayoutEngine(calendar: calendar, hourHeight: 60, availableWidth: 200)
            .layout(events: [short], for: day)
            .first

        XCTAssertEqual(layout?.height, AppConstants.minimumEventHeight)
    }

    func testDSTDayStillUsesTwentyFourVisualRows() {
        var newYork = Calendar(identifier: .gregorian)
        newYork.timeZone = TimeZone(identifier: "America/New_York")!
        let day = fixedDate(year: 2026, month: 3, day: 8, hour: 0, calendar: newYork)
        let event = event(
            "DST",
            start: fixedDate(year: 2026, month: 3, day: 8, hour: 3, calendar: newYork),
            end: fixedDate(year: 2026, month: 3, day: 8, hour: 4, calendar: newYork)
        )

        let layouts = TimelineLayoutEngine(calendar: newYork, hourHeight: 50, availableWidth: 100)
            .layout(events: [event], for: day)

        XCTAssertEqual(24 * 50, 1_200)
        XCTAssertEqual(layouts.first?.y, 150)
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    private func fixedDate(
        year: Int,
        month: Int,
        day: Int,
        hour: Int,
        minute: Int = 0,
        calendar: Calendar? = nil
    ) -> Date {
        let cal = calendar ?? self.calendar
        return cal.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private func event(_ title: String, start: Date, end: Date) -> CalendarEvent {
        CalendarEvent(
            id: title,
            title: title,
            calendarID: "work",
            calendarName: "Work",
            calendarColorHex: "#3366FF",
            startDate: start,
            endDate: end,
            isAllDay: false,
            location: nil,
            notesHTML: nil,
            displayStatus: .normal
        )
    }
}
