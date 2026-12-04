import XCTest

final class ParserRegistryTests: XCTestCase {
    func testVerifiedAndHonorGames() {
        for game in [NYTGame.wordle, .connections, .strands, .mini] {
            XCTAssertEqual(ParserRegistry.mode(for: game), .verified, game.rawValue)
        }
        for game in [NYTGame.spellingBee, .letterBoxed, .tiles, .sudoku, .pips, .crossword] {
            XCTAssertEqual(ParserRegistry.mode(for: game), .honor, game.rawValue)
        }
    }

    func testParseAllFindsOnlyTheMatchingGame() {
        let results = ParserRegistry.parseAll("Wordle 1,994 3/6", now: TestClock.today, calendar: TestClock.calendar)
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.puzzleID?.game, .wordle)
    }

    func testParseAllIgnoresJunk() {
        XCTAssertTrue(ParserRegistry.parseAll("hello there", now: TestClock.today).isEmpty)
    }
}
