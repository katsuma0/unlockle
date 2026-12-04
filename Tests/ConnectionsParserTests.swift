import XCTest

final class ConnectionsParserTests: XCTestCase {
    let parser = ConnectionsParser(calendar: TestClock.calendar)
    let now = TestClock.today

    func testSolvedPerfect() {
        let text = """
        Connections
        Puzzle #1,272
        🟨🟨🟨🟨
        🟩🟩🟩🟩
        🟦🟦🟦🟦
        🟪🟪🟪🟪
        """
        guard case .solved(let id) = parser.parse(text, now: now) else { return XCTFail() }
        XCTAssertEqual(id.label, "#1,272")
    }

    func testSolvedWithMistakes() {
        let text = """
        Connections
        Puzzle #1,272
        🟨🟩🟨🟨
        🟨🟨🟨🟨
        🟦🟪🟦🟦
        🟩🟩🟩🟩
        🟦🟦🟦🟦
        🟪🟪🟪🟪
        """
        guard case .solved = parser.parse(text, now: now) else { return XCTFail() }
    }

    func testFailed() {
        let text = """
        Connections
        Puzzle #1,272
        🟨🟩🟨🟨
        🟨🟨🟨🟨
        🟦🟪🟦🟦
        🟦🟪🟦🟩
        🟦🟪🟩🟩
        """
        guard case .failed = parser.parse(text, now: now) else { return XCTFail() }
    }

    func testSpacesInRowsAndExtraLines() {
        let text = "\n Connections \nPuzzle # 1272\n🟨 🟨 🟨 🟨\n\n🟩🟩🟩🟩\n🟦🟦🟦🟦\n🟪🟪🟪🟪\nPlay at nytimes.com\n"
        guard case .solved = parser.parse(text, now: now) else { return XCTFail() }
    }

    func testWrongDay() {
        let text = "Connections\nPuzzle #100\n🟨🟨🟨🟨\n🟩🟩🟩🟩\n🟦🟦🟦🟦\n🟪🟪🟪🟪"
        guard case .wrongDay = parser.parse(text, now: now) else { return XCTFail() }
        // #100 ran on 2023-09-19.
        guard case .solved = parser.parse(text, now: TestClock.date(2023, 9, 19)) else { return XCTFail() }
    }

    func testJunk() {
        XCTAssertEqual(parser.parse("Connections\nPuzzle #1,272", now: now), .notRecognized)
        XCTAssertEqual(parser.parse("🟨🟨🟨🟨", now: now), .notRecognized)
        XCTAssertEqual(parser.parse("Wordle 1,994 3/6", now: now), .notRecognized)
    }
}
