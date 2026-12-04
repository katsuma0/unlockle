import XCTest

final class StrandsParserTests: XCTestCase {
    let parser = StrandsParser(calendar: TestClock.calendar)
    let now = TestClock.today

    func testSolved() {
        let text = """
        Strands #1,006
        “Stay in your lane”
        🔵🔵🔵🔵
        🟡🔵🔵
        """
        guard case .solved(let id) = parser.parse(text, now: now) else { return XCTFail() }
        XCTAssertEqual(id.label, "#1,006")
    }

    func testHintsAndStraightQuotes() {
        let text = "Strands #1006\n\"Something sweet\"\n💡🔵💡🔵\n🔵🟡🔵🔵\n"
        guard case .solved = parser.parse(text, now: now) else { return XCTFail() }
    }

    func testKnownEpochPoints() {
        let row = "\n“Theme”\n🔵🔵🟡🔵"
        guard case .solved = parser.parse("Strands #200" + row, now: TestClock.date(2024, 9, 19)) else { return XCTFail() }
        guard case .solved = parser.parse("Strands #300" + row, now: TestClock.date(2024, 12, 28)) else { return XCTFail() }
        guard case .solved = parser.parse("Strands #669" + row, now: TestClock.date(2026, 1, 1)) else { return XCTFail() }
    }

    func testWrongDay() {
        guard case .wrongDay = parser.parse("Strands #900\n“Old one”\n🔵🔵🔵🟡", now: now) else { return XCTFail() }
    }

    func testJunk() {
        XCTAssertEqual(parser.parse("Strands #1,006", now: now), .notRecognized)
        XCTAssertEqual(parser.parse("I like strands of pasta", now: now), .notRecognized)
        XCTAssertEqual(parser.parse("", now: now), .notRecognized)
    }
}
