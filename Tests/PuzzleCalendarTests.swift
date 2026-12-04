import XCTest

final class PuzzleCalendarTests: XCTestCase {
    let cal = TestClock.calendar

    func testWordleEpochAgainstKnownPuzzles() {
        XCTAssertEqual(cal.expectedNumber(epoch: .wordle, now: TestClock.date(2021, 6, 19)), 0)
        XCTAssertEqual(cal.expectedNumber(epoch: .wordle, now: TestClock.date(2024, 3, 15)), 1000)
        XCTAssertEqual(cal.expectedNumber(epoch: .wordle, now: TestClock.date(2025, 12, 3)), 1628)
        XCTAssertEqual(cal.expectedNumber(epoch: .wordle, now: TestClock.today), 1994)
    }

    func testConnectionsEpochAgainstKnownPuzzles() {
        XCTAssertEqual(cal.expectedNumber(epoch: .connections, now: TestClock.date(2023, 6, 12)), 1)
        XCTAssertEqual(cal.expectedNumber(epoch: .connections, now: TestClock.date(2023, 9, 19)), 100)
        XCTAssertEqual(cal.expectedNumber(epoch: .connections, now: TestClock.today), 1272)
    }

    func testStrandsEpochAgainstKnownPuzzles() {
        XCTAssertEqual(cal.expectedNumber(epoch: .strands, now: TestClock.date(2024, 3, 4)), 1)
        XCTAssertEqual(cal.expectedNumber(epoch: .strands, now: TestClock.date(2024, 9, 19)), 200)
        XCTAssertEqual(cal.expectedNumber(epoch: .strands, now: TestClock.date(2024, 12, 28)), 300)
        XCTAssertEqual(cal.expectedNumber(epoch: .strands, now: TestClock.date(2026, 1, 1)), 669)
    }

    func testMidnightBoundaries() {
        XCTAssertEqual(cal.expectedNumber(epoch: .wordle, now: TestClock.date(2026, 12, 4, 0, 0)), 1994)
        XCTAssertEqual(cal.expectedNumber(epoch: .wordle, now: TestClock.date(2026, 12, 4, 23, 59)), 1994)
        XCTAssertEqual(cal.expectedNumber(epoch: .wordle, now: TestClock.date(2026, 12, 5, 0, 0)), 1995)
    }

    func testDaylightSavingDoesNotSkipADay() {
        // US clocks jumped forward on 2026-03-08 and back on 2026-11-01.
        XCTAssertEqual(cal.daysBetween(TestClock.date(2026, 3, 7, 23, 30), TestClock.date(2026, 3, 8, 0, 30)), 1)
        XCTAssertEqual(cal.daysBetween(TestClock.date(2026, 10, 31, 23, 30), TestClock.date(2026, 11, 1, 23, 30)), 1)
    }

    func testDayKey() {
        XCTAssertEqual(cal.dayKey(for: TestClock.today), "2026-12-04")
        XCTAssertEqual(cal.dayKey(for: TestClock.date(2026, 12, 4, 23, 59)), "2026-12-04")
        XCTAssertEqual(cal.dayKey(for: TestClock.date(2026, 12, 5, 0, 0)), "2026-12-05")
    }

    func testStartOfNextDay() {
        XCTAssertEqual(cal.startOfNextDay(after: TestClock.today), TestClock.date(2026, 12, 5, 0, 0))
    }
}
