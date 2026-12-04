import Foundation

/// The one place that decides which games are Verified.
/// To verify a new game: write a `GameResultParser`, add it to `make(...)`.
enum ParserRegistry {
    static func make(calendar: PuzzleCalendar = PuzzleCalendar()) -> [GameResultParser] {
        [
            WordleParser(calendar: calendar),
            ConnectionsParser(calendar: calendar),
            StrandsParser(calendar: calendar),
            MiniParser(calendar: calendar),
        ]
    }

    static func parser(for game: NYTGame, calendar: PuzzleCalendar = PuzzleCalendar()) -> GameResultParser? {
        make(calendar: calendar).first { $0.game == game }
    }

    static func mode(for game: NYTGame) -> VerificationMode {
        (parser(for: game)?.isReliable ?? false) ? .verified : .honor
    }

    /// Runs every reliable parser and keeps the ones that recognized something.
    static func parseAll(_ text: String, now: Date, calendar: PuzzleCalendar = PuzzleCalendar()) -> [ParseResult] {
        make(calendar: calendar)
            .filter(\.isReliable)
            .map { $0.parse(text, now: now) }
            .filter { $0 != .notRecognized }
    }
}
