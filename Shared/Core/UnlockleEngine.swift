import Foundation

/// What a share or paste did, phrased for you.
struct ShareOutcome: Equatable {
    enum Kind: Equatable { case counted, alreadyCounted, notCounted, error }
    let kind: Kind
    let message: String
    let unlockedNow: Bool
}

enum EmergencyError: Error, Equatable {
    case noneLeft(nextRefill: Date?)
    case alreadyActive
    case alreadyOpen

    var message: String {
        switch self {
        case .noneLeft: "You've used both emergency unlocks this week. You'll get one back 7 days after you used it."
        case .alreadyActive: "You're already in an emergency unlock."
        case .alreadyOpen: "Everything's already open. Save your emergency unlock for a real emergency."
        }
    }
}

/// The brains. Every target (app, share extension, monitor) builds one of
/// these over the same App Group store, so they all agree on what's locked.
final class UnlockleEngine {
    let store: StateStore
    let shields: ShieldController
    let scheduler: ActivityScheduler?
    let calendar: PuzzleCalendar
    private let clock: () -> Date

    init(store: StateStore,
         shields: ShieldController,
         scheduler: ActivityScheduler? = nil,
         calendar: PuzzleCalendar = PuzzleCalendar(),
         clock: @escaping () -> Date = { Date() }) {
        self.store = store
        self.shields = shields
        self.scheduler = scheduler
        self.calendar = calendar
        self.clock = clock
    }

    var now: Date { clock() }

    // MARK: - State

    var settings: UnlockleSettings {
        get { store.settings }
        set {
            store.settings = newValue
            refreshShields()
        }
    }

    /// Today's progress. Anything saved on an earlier day is thrown out.
    var progress: DayProgress {
        let key = calendar.dayKey(for: now)
        if let saved = store.progress, saved.dayKey == key { return saved }
        return DayProgress(dayKey: key)
    }

    var emergency: EmergencyState { store.emergency }

    var isUnlockedToday: Bool {
        UnlockRules.isSatisfied(settings: settings, progress: progress)
    }

    var isEmergencyActive: Bool { emergency.isActive(now: now) }

    /// Should your picked apps be shielded right now?
    var shouldShield: Bool { !isUnlockedToday && !isEmergencyActive }

    func status(for game: NYTGame) -> GameStatus { progress.status(for: game) }

    // MARK: - Day rollover

    /// Wipes yesterday's progress if the day changed. Returns true if it did.
    @discardableResult
    func rolloverIfNeeded() -> Bool {
        let key = calendar.dayKey(for: now)
        guard store.progress?.dayKey != key else { return false }
        store.progress = DayProgress(dayKey: key)
        return true
    }

    /// Called by the monitor when the daily window starts (local midnight).
    /// Safe to call any time: it only resets if the day actually changed.
    func handleDayStart() {
        rolloverIfNeeded()
        expireEmergencyIfNeeded()
        refreshShields()
    }

    func refreshShields() {
        if shouldShield {
            shields.applyShields()
        } else {
            shields.clearShields()
        }
    }

    // MARK: - Recording results

    /// Run every parser over shared or pasted text and save what it finds.
    @discardableResult
    func ingest(_ text: String) -> ShareOutcome {
        rolloverIfNeeded()
        let results = ParserRegistry.parseAll(text, now: now, calendar: calendar)
        guard !results.isEmpty else {
            return ShareOutcome(
                kind: .error,
                message: "Couldn't find a puzzle result in that. Share it straight from the game, or copy the whole result and paste again.",
                unlockedNow: false)
        }
        let wasUnlocked = isUnlockedToday
        let outcomes = results.map(record)
        let unlockedNow = !wasUnlocked && isUnlockedToday
        refreshShields()

        let counted = outcomes.filter { $0.kind == .counted }
        if counted.count > 1 {
            let names = zip(results, outcomes)
                .filter { $0.1.kind == .counted }
                .compactMap { $0.0.puzzleID?.game.shortName }
            let joined = ListFormatter.localizedString(byJoining: names)
            return ShareOutcome(kind: .counted, message: "\(joined) counted. " + progressLine(), unlockedNow: unlockedNow)
        }
        let best = counted.first ?? outcomes.first { $0.kind == .alreadyCounted } ?? outcomes[0]
        return ShareOutcome(kind: best.kind, message: best.message, unlockedNow: unlockedNow)
    }

    private func record(_ result: ParseResult) -> ShareOutcome {
        guard let id = result.puzzleID else {
            return ShareOutcome(kind: .error, message: "That didn't look like a result.", unlockedNow: false)
        }
        let name = id.game.shortName
        var today = progress
        let current = today.status(for: id.game)
        let isSelected = settings.selectedGames.contains(id.game)

        switch result {
        case .wrongDay:
            return ShareOutcome(kind: .error, message: Self.wrongDayMessage(id), unlockedNow: false)

        case .solved:
            if current == .done {
                return ShareOutcome(kind: .alreadyCounted, message: "You already got credit for today's \(name).", unlockedNow: false)
            }
            today.set(.done, for: id.game)
            today.countedPuzzles[id.game.rawValue] = id.label
            store.progress = today
            guard isSelected else {
                return ShareOutcome(kind: .notCounted,
                                    message: "Nice \(name). It's not on your list, though. Add it in Settings if you want it to count.",
                                    unlockedNow: false)
            }
            return ShareOutcome(kind: .counted, message: "\(name) counted. " + progressLine(), unlockedNow: false)

        case .failed:
            if current == .done {
                return ShareOutcome(kind: .alreadyCounted, message: "You already got credit for today's \(name).", unlockedNow: false)
            }
            today.set(.failed, for: id.game)
            today.countedPuzzles[id.game.rawValue] = id.label
            store.progress = today
            if settings.lossesCount && isSelected {
                return ShareOutcome(kind: .counted, message: "Rough one, but \(name) counts. " + progressLine(), unlockedNow: false)
            }
            return ShareOutcome(kind: .notCounted,
                                message: "That \(name) didn't go your way, so it doesn't count. You can let losses count in Settings.",
                                unlockedNow: false)

        case .notRecognized:
            return ShareOutcome(kind: .error, message: "That didn't look like a result.", unlockedNow: false)
        }
    }

    static func wrongDayMessage(_ id: PuzzleID) -> String {
        let name = id.game.shortName
        switch id.daysFromToday {
        case -1: return "That's yesterday's \(name)."
        case ..<(-1): return "That's an old \(name) (\(id.label)). Play today's and share that one."
        case 1: return "That's tomorrow's \(name). Come back after midnight."
        default: return "That \(name) (\(id.label)) doesn't match today's date. Is your phone's clock right?"
        }
    }

    /// "1 of 2 done." or "Everything's open. Enjoy."
    func progressLine() -> String {
        if isUnlockedToday { return "Everything's open. Enjoy." }
        let done = UnlockRules.doneCount(settings: settings, progress: progress)
        let needed = UnlockRules.neededCount(settings: settings)
        return "\(done) of \(needed) done."
    }

    // MARK: - Honor games

    /// Tick or untick "I finished it" for an Honor game. Verified games
    /// have to go through a share, so this ignores them.
    func setHonor(_ game: NYTGame, finished: Bool) {
        guard ParserRegistry.mode(for: game) == .honor else { return }
        rolloverIfNeeded()
        var today = progress
        today.set(finished ? .done : .notDone, for: game)
        store.progress = today
        refreshShields()
    }

    // MARK: - Emergency unlock

    /// Opens everything for 15 minutes. Max 2 in any 7 days.
    @discardableResult
    func startEmergencyUnlock() throws -> Date {
        let now = self.now
        var state = store.emergency
        if state.isActive(now: now) { throw EmergencyError.alreadyActive }
        if isUnlockedToday { throw EmergencyError.alreadyOpen }
        guard state.remaining(now: now) > 0 else {
            throw EmergencyError.noneLeft(nextRefill: state.nextRefill(now: now))
        }
        let until = now.addingTimeInterval(EmergencyState.duration)
        state.uses = state.usesInWindow(now: now) + [now]
        state.activeUntil = until
        store.emergency = state
        // If scheduling fails the app still re-locks the next time it runs.
        try? scheduler?.scheduleEmergencyRelock(from: now, to: until)
        refreshShields()
        return until
    }

    /// Called by the monitor when the emergency window ends.
    func endEmergencyUnlock() {
        var state = store.emergency
        state.activeUntil = nil
        store.emergency = state
        scheduler?.cancelEmergencyRelock()
        refreshShields()
    }

    /// Clears an emergency unlock whose time is up.
    func expireEmergencyIfNeeded() {
        var state = store.emergency
        guard let until = state.activeUntil, now >= until else { return }
        state.activeUntil = nil
        store.emergency = state
    }
}
