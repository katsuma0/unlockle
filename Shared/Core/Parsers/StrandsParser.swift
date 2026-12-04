import Foundation

/// "Strands #669" / the theme in quotes / rows of 🔵 🟡 💡.
/// The game only lets you share once you've found every word, so a share
/// means you finished.
struct StrandsParser: GameResultParser {
    let game = NYTGame.strands
    var calendar = PuzzleCalendar()

    static let marks: Set<Character> = ["🔵", "🟡", "💡"]

    func parse(_ text: String, now: Date) -> ParseResult {
        let cleaned = ShareText.clean(text)
        guard let groups = ShareText.firstMatch(#"strands\s*#\s*([0-9][0-9,. ]*[0-9]|[0-9])"#, in: cleaned),
              let number = ShareText.number(groups[1]) else {
            return .notRecognized
        }
        let hasRow = ShareText.lines(cleaned).contains { line in
            let chars = line.filter { !$0.isWhitespace }
            return !chars.isEmpty && chars.allSatisfy { Self.marks.contains($0) }
        }
        guard hasRow else { return .notRecognized }

        let check = NumberedPuzzleCheck(epoch: .strands, calendar: calendar, tolerance: 1)
        let (id, isToday) = check.puzzleID(game: game, number: number, now: now)
        return isToday ? .solved(id) : .wrongDay(id)
    }
}
