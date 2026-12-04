import Foundation

/// "I solved the 12/4/2026 New York Times Mini Crossword in 0:45!"
/// The date has to be today. No partial credit, no time zone wiggle.
struct MiniParser: GameResultParser {
    let game = NYTGame.mini
    var calendar = PuzzleCalendar()

    func parse(_ text: String, now: Date) -> ParseResult {
        let cleaned = ShareText.clean(text)
        // Allows an optional weekday ("the Saturday 12/6/2025 ...") and
        // either "Mini Crossword" or just "Mini".
        let pattern = #"solved\s+the\s+(?:[a-z]+,?\s+)?(\d{1,2})/(\d{1,2})/(\d{4})\s+new\s+york\s+times\s+mini"#
        guard let g = ShareText.firstMatch(pattern, in: cleaned),
              let month = Int(g[1]), let day = Int(g[2]), let year = Int(g[3]),
              (1...12).contains(month), (1...31).contains(day),
              let puzzleDate = calendar.date(year: year, month: month, day: day) else {
            return .notRecognized
        }
        let offset = calendar.daysBetween(now, puzzleDate)
        let id = PuzzleID(game: game, label: "\(month)/\(day)/\(year)", daysFromToday: offset)
        return offset == 0 ? .solved(id) : .wrongDay(id)
    }
}
