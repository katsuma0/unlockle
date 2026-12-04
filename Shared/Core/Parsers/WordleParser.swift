import Foundation

/// "Wordle 1,628 4/6" (or "X/6" for a loss, "4/6*" in hard mode).
struct WordleParser: GameResultParser {
    let game = NYTGame.wordle
    var calendar = PuzzleCalendar()

    func parse(_ text: String, now: Date) -> ParseResult {
        let cleaned = ShareText.clean(text)
        let pattern = #"wordle\s+#?([0-9][0-9,. ]*?)\s+([1-6x])\s*/\s*6"#
        guard let groups = ShareText.firstMatch(pattern, in: cleaned),
              let number = ShareText.number(groups[1]) else {
            return .notRecognized
        }
        let check = NumberedPuzzleCheck(epoch: .wordle, calendar: calendar, tolerance: 1)
        let (id, isToday) = check.puzzleID(game: game, number: number, now: now)
        guard isToday else { return .wrongDay(id) }
        return groups[2].lowercased() == "x" ? .failed(id) : .solved(id)
    }
}
