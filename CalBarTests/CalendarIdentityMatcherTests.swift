import XCTest
@testable import CalBar

final class CalendarIdentityMatcherTests: XCTestCase {
    func testMatchesByIdentifierFirst() {
        let stored = identity(id: "old", title: "Work")
        let exact = display(identity(id: "old", title: "Renamed"))
        let fuzzy = display(identity(id: "new", title: "Work"))

        let match = CalendarIdentityMatcher.match(stored: stored, available: [fuzzy, exact])

        XCTAssertEqual(match?.id, "old")
    }

    func testFallsBackWhenIdentifierChanges() {
        let stored = identity(id: "old", title: "Work")
        let available = display(identity(id: "new", title: "Work"))

        let match = CalendarIdentityMatcher.match(stored: stored, available: [available])

        XCTAssertEqual(match?.id, "new")
    }

    private func identity(id: String, title: String) -> CalendarIdentity {
        CalendarIdentity(
            calendarIdentifier: id,
            sourceTitle: "iCloud",
            sourceType: "calDAV",
            calendarTitle: title,
            calendarType: "calDAV",
            colorHex: "#112233"
        )
    }

    private func display(_ identity: CalendarIdentity) -> CalendarDisplay {
        CalendarDisplay(
            identity: identity,
            title: identity.calendarTitle,
            sourceTitle: identity.sourceTitle,
            colorHex: identity.colorHex
        )
    }
}
