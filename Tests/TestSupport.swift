import Foundation

enum TestClock {
    static let timeZone = TimeZone(identifier: "America/New_York")!
    static let calendar = PuzzleCalendar(calendar: PuzzleCalendar.localGregorian(timeZone: timeZone))

    /// Local wall-clock time in New York.
    static func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, _ min: Int = 0) -> Date {
        calendar.calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    /// Friday, Dec 4 2026, noon. Wordle #1,994, Connections #1,272, Strands #1,006.
    static let today = date(2026, 12, 4)
}
