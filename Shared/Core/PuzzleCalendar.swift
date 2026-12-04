import Foundation

/// Date math for daily puzzles. Everything works in whole local calendar days,
/// so daylight saving shifts can't knock a number off by one.
struct PuzzleCalendar: Sendable {
    var calendar: Calendar

    init(calendar: Calendar = PuzzleCalendar.localGregorian()) {
        self.calendar = calendar
    }

    static func localGregorian(timeZone: TimeZone = .current) -> Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        return cal
    }

    func date(year: Int, month: Int, day: Int) -> Date? {
        calendar.date(from: DateComponents(year: year, month: month, day: day))
    }

    /// Whole days from `from` to `to`, by local calendar day.
    func daysBetween(_ from: Date, _ to: Date) -> Int {
        let a = calendar.startOfDay(for: from)
        let b = calendar.startOfDay(for: to)
        return calendar.dateComponents([.day], from: a, to: b).day ?? 0
    }

    /// The puzzle number you should be playing today, given the date of a
    /// known puzzle and its number.
    func expectedNumber(epoch: PuzzleEpoch, now: Date) -> Int {
        guard let start = date(year: epoch.year, month: epoch.month, day: epoch.day) else { return epoch.number }
        return epoch.number + daysBetween(start, now)
    }

    /// "yyyy-MM-dd" for the local day containing `date`.
    func dayKey(for date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    func startOfNextDay(after date: Date) -> Date {
        let start = calendar.startOfDay(for: date)
        return calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
    }
}

/// A puzzle number pinned to the date it ran.
struct PuzzleEpoch: Sendable {
    let number: Int
    let year: Int
    let month: Int
    let day: Int

    /// Wordle #0 ran 2021-06-19. Checked: #1000 was 2024-03-15.
    static let wordle = PuzzleEpoch(number: 0, year: 2021, month: 6, day: 19)
    /// Connections #1 ran 2023-06-12. Checked: #100 was 2023-09-19.
    static let connections = PuzzleEpoch(number: 1, year: 2023, month: 6, day: 12)
    /// Strands #1 ran 2024-03-04 (the beta launch). Checked: #200 was
    /// 2024-09-19, #300 was 2024-12-28, #669 was 2026-01-01.
    static let strands = PuzzleEpoch(number: 1, year: 2024, month: 3, day: 4)
}
