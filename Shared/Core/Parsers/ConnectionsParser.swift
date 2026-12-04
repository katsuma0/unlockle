import Foundation

/// "Connections" / "Puzzle #1,234" / up to 8 rows of four colored squares.
/// You solved it if four rows are each a single color.
struct ConnectionsParser: GameResultParser {
    let game = NYTGame.connections
    var calendar = PuzzleCalendar()

    static let squares: Set<Character> = ["🟨", "🟩", "🟦", "🟪"]

    func parse(_ text: String, now: Date) -> ParseResult {
        let cleaned = ShareText.clean(text)
        guard cleaned.range(of: "connections", options: .caseInsensitive) != nil,
              let groups = ShareText.firstMatch(#"puzzle\s*#\s*([0-9][0-9,. ]*[0-9]|[0-9])"#, in: cleaned),
              let number = ShareText.number(groups[1]) else {
            return .notRecognized
        }

        let rows: [[Character]] = ShareText.lines(cleaned).compactMap { line in
            let chars = line.filter { !$0.isWhitespace }
            guard !chars.isEmpty, chars.allSatisfy({ Self.squares.contains($0) }) else { return nil }
            return Array(chars)
        }
        guard !rows.isEmpty else { return .notRecognized }

        let check = NumberedPuzzleCheck(epoch: .connections, calendar: calendar, tolerance: 1)
        let (id, isToday) = check.puzzleID(game: game, number: number, now: now)
        guard isToday else { return .wrongDay(id) }

        let solvedRows = rows.filter { $0.count == 4 && Set($0).count == 1 }.count
        return solvedRows >= 4 ? .solved(id) : .failed(id)
    }
}
