import Foundation

/// Which puzzle a share result was for.
struct PuzzleID: Equatable, Hashable, Sendable {
    let game: NYTGame
    /// What you'd recognize: "#1,628" or "12/4/2026".
    let label: String
    /// 0 means today's. -1 is yesterday's, and so on.
    let daysFromToday: Int
}

enum ParseResult: Equatable, Sendable {
    case solved(PuzzleID)
    case failed(PuzzleID)
    case wrongDay(PuzzleID)
    case notRecognized

    var puzzleID: PuzzleID? {
        switch self {
        case .solved(let id), .failed(let id), .wrongDay(let id): id
        case .notRecognized: nil
        }
    }
}

protocol GameResultParser: Sendable {
    var game: NYTGame { get }
    /// Set to false if the share format looks off. The game then falls back
    /// to Honor mode, but the parser stays around for when it's fixed.
    var isReliable: Bool { get }
    func parse(_ text: String, now: Date) -> ParseResult
}

extension GameResultParser {
    var isReliable: Bool { true }
}

/// Small helpers the parsers share.
enum ShareText {
    /// Normalizes odd spaces and line endings, drops emoji variation selectors.
    static func clean(_ text: String) -> String {
        var s = text
        s = s.replacingOccurrences(of: "\r\n", with: "\n")
        s = s.replacingOccurrences(of: "\r", with: "\n")
        for odd in ["\u{00A0}", "\u{2007}", "\u{202F}", "\u{2009}"] {
            s = s.replacingOccurrences(of: odd, with: " ")
        }
        s = s.replacingOccurrences(of: "\u{FE0F}", with: "")
        s = s.replacingOccurrences(of: "\u{200D}", with: "")
        return s
    }

    static func lines(_ text: String) -> [String] {
        clean(text)
            .split(separator: "\n", omittingEmptySubsequences: true)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// "1,628" / "1.628" / "1 628" -> 1628.
    static func number(_ raw: String) -> Int? {
        let digits = raw.filter(\.isASCII).filter(\.isNumber)
        guard !digits.isEmpty, digits.count < 9 else { return nil }
        return Int(digits)
    }

    static func formatted(_ n: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.locale = Locale(identifier: "en_US")
        return f.string(from: NSNumber(value: n)) ?? String(n)
    }

    /// First match of `pattern` in `text`, returning capture groups.
    static func firstMatch(_ pattern: String, in text: String) -> [String]? {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let ns = text as NSString
        guard let m = re.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)) else { return nil }
        return (0..<m.numberOfRanges).map { i in
            let r = m.range(at: i)
            return r.location == NSNotFound ? "" : ns.substring(with: r)
        }
    }
}

/// Shared logic for games that number their puzzles by day.
struct NumberedPuzzleCheck: Sendable {
    let epoch: PuzzleEpoch
    let calendar: PuzzleCalendar
    /// How far off the expected number we'll still accept, for time zones.
    let tolerance: Int

    func puzzleID(game: NYTGame, number: Int, now: Date) -> (PuzzleID, isToday: Bool) {
        let offset = number - calendar.expectedNumber(epoch: epoch, now: now)
        let id = PuzzleID(game: game, label: "#" + ShareText.formatted(number), daysFromToday: offset)
        return (id, abs(offset) <= tolerance)
    }
}
