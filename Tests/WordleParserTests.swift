import XCTest

final class WordleParserTests: XCTestCase {
    let parser = WordleParser(calendar: TestClock.calendar)
    let now = TestClock.today

    func testSolved() {
        let text = """
        Wordle 1,994 4/6

        ⬛🟨⬛⬛⬛
        ⬛⬛🟩🟨⬛
        🟩🟩🟩⬛🟩
        🟩🟩🟩🟩🟩
        """
        guard case .solved(let id) = parser.parse(text, now: now) else { return XCTFail() }
        XCTAssertEqual(id.label, "#1,994")
        XCTAssertEqual(id.daysFromToday, 0)
    }

    func testFailed() {
        let text = "Wordle 1,994 X/6\n\n⬛⬛⬛⬛⬛"
        guard case .failed = parser.parse(text, now: now) else { return XCTFail() }
    }

    func testHardModeAsteriskAndNoComma() {
        guard case .solved = parser.parse("Wordle 1994 3/6*", now: now) else { return XCTFail() }
    }

    func testToleratesMessySpacing() {
        let text = "  \n\nwordle\u{00A0}1,994\u{00A0} 2 /6 \n\n🟩🟩🟩🟩🟩\nhttps://example.com"
        guard case .solved = parser.parse(text, now: now) else { return XCTFail() }
    }

    func testOneDayOffIsAcceptedForTimeZones() {
        guard case .solved = parser.parse("Wordle 1,993 5/6", now: now) else { return XCTFail() }
        guard case .solved = parser.parse("Wordle 1,995 5/6", now: now) else { return XCTFail() }
    }

    func testWrongDay() {
        guard case .wrongDay(let id) = parser.parse("Wordle 1,628 4/6", now: now) else { return XCTFail() }
        XCTAssertEqual(id.label, "#1,628")
        XCTAssertEqual(id.daysFromToday, -366)
    }

    func testJunk() {
        XCTAssertEqual(parser.parse("", now: now), .notRecognized)
        XCTAssertEqual(parser.parse("I love wordle so much 4/6", now: now), .notRecognized)
        XCTAssertEqual(parser.parse("Wordle 1,994 7/6", now: now), .notRecognized)
        XCTAssertEqual(parser.parse("Connections\nPuzzle #1,272", now: now), .notRecognized)
    }

    /// The header the brief gave, on the day it actually ran.
    func testSampleHeaderOnItsOwnDay() {
        let day = TestClock.date(2025, 12, 3)
        guard case .solved = parser.parse("Wordle 1,628 4/6", now: day) else { return XCTFail() }
    }
}
