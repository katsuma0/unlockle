import Foundation

enum GameStatus: String, Codable, Sendable {
    case notDone
    case done
    case failed

    var label: String {
        switch self {
        case .notDone: "Not done"
        case .done: "Done"
        case .failed: "Failed"
        }
    }
}

enum UnlockRule: String, Codable, CaseIterable, Identifiable, Sendable {
    case all
    case any

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: "All selected games"
        case .any: "Any one game"
        }
    }
}

/// Your choices. Lives in the App Group so every extension sees the same thing.
struct UnlockleSettings: Codable, Equatable, Sendable {
    var selectedGames: [NYTGame] = [.wordle, .connections]
    var rule: UnlockRule = .all
    /// When on, an "X/6" Wordle or a busted Connections still counts as done.
    var lossesCount: Bool = false
    var hasOnboarded: Bool = false
}

/// What happened today. `dayKey` is the local calendar day, "yyyy-MM-dd".
struct DayProgress: Codable, Equatable, Sendable {
    var dayKey: String
    var statuses: [String: GameStatus] = [:]
    /// Puzzle labels we've already counted, so you see a friendly
    /// "already counted" instead of a confusing double entry.
    var countedPuzzles: [String: String] = [:]

    func status(for game: NYTGame) -> GameStatus {
        statuses[game.rawValue] ?? .notDone
    }

    mutating func set(_ status: GameStatus, for game: NYTGame) {
        statuses[game.rawValue] = status
    }
}

/// Emergency unlock bookkeeping.
struct EmergencyState: Codable, Equatable, Sendable {
    var uses: [Date] = []
    var activeUntil: Date?

    static let duration: TimeInterval = 15 * 60
    static let maxPerWindow = 2
    static let window: TimeInterval = 7 * 24 * 60 * 60

    func usesInWindow(now: Date) -> [Date] {
        uses.filter { now.timeIntervalSince($0) < Self.window && $0 <= now }
    }

    func remaining(now: Date) -> Int {
        max(0, Self.maxPerWindow - usesInWindow(now: now).count)
    }

    func isActive(now: Date) -> Bool {
        guard let until = activeUntil else { return false }
        return now < until
    }

    /// When the oldest use in the window drops off and you get one back.
    func nextRefill(now: Date) -> Date? {
        usesInWindow(now: now).min().map { $0.addingTimeInterval(Self.window) }
    }
}
