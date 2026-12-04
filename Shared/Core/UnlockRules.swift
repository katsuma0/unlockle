import Foundation

enum UnlockRules {
    /// Does this game count toward unlocking today?
    static func counts(_ status: GameStatus, lossesCount: Bool) -> Bool {
        switch status {
        case .done: true
        case .failed: lossesCount
        case .notDone: false
        }
    }

    /// True when today's results open everything up.
    /// No games picked means nothing to unlock with, so it stays locked.
    static func isSatisfied(settings: UnlockleSettings, progress: DayProgress) -> Bool {
        let games = settings.selectedGames
        guard !games.isEmpty else { return false }
        let finished = games.filter { counts(progress.status(for: $0), lossesCount: settings.lossesCount) }
        switch settings.rule {
        case .all: return finished.count == games.count
        case .any: return !finished.isEmpty
        }
    }

    static func doneCount(settings: UnlockleSettings, progress: DayProgress) -> Int {
        settings.selectedGames.filter { counts(progress.status(for: $0), lossesCount: settings.lossesCount) }.count
    }

    /// How many you need to finish: all of them, or just one.
    static func neededCount(settings: UnlockleSettings) -> Int {
        settings.rule == .all ? settings.selectedGames.count : min(1, settings.selectedGames.count)
    }
}
