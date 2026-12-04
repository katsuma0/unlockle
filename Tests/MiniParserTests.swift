import XCTest

final class MiniParserTests: XCTestCase {
    let parser = MiniParser(calendar: TestClock.calendar)
    let now = TestClock.today

    func testSolved() {
        let text = "I solved the 12/4/2026 New York Times Mini Crossword in 0:45!\nhttps://www.nytimes.com/crosswords"
        guard case .solved(let id) = parser.parse(text, now: now) else { return XCTFail() }
        XCTAssertEqual(id.label, "12/4/2026")
    }

    func testWeekdayAndPaddedDate() {
        let text = "I solved the Friday 12/04/2026 New York Times Mini Crossword in 1:12!"
        guard case .solved = parser.parse(text, now: now) else { return XCTFail() }
    }

    func testYesterday() {
        let text = "I solved the 12/3/2026 New York Times Mini Crossword in 0:31!"
        guard case .wrongDay(let id) = parser.parse(text, now: now) else { return XCTFail() }
        XCTAssertEqual(id.daysFromToday, -1)
    }

    func testTomorrowIsWrongDayToo() {
        let text = "I solved the 12/5/2026 New York Times Mini Crossword in 0:31!"
        guard case .wrongDay(let id) = parser.parse(text, now: now) else { return XCTFail() }
        XCTAssertEqual(id.daysFromToday, 1)
    }

    func testJunk() {
        XCTAssertEqual(parser.parse("I solved the 13/40/2026 New York Times Mini Crossword in 0:31!", now: now), .notRecognized)
        XCTAssertEqual(parser.parse("I solved the crossword", now: now), .notRecognized)
        XCTAssertEqual(parser.parse("", now: now), .notRecognized)
    }
}
