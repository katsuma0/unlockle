import XCTest

final class EngineTests: XCTestCase {
    var defaults: UserDefaults!
    var suite: String!
    var shields: MockShieldController!
    var scheduler: MockActivityScheduler!
    var now = TestClock.today

    override func setUp() {
        suite = "unlockle.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
        shields = MockShieldController()
        scheduler = MockActivityScheduler()
        now = TestClock.today
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
    }

    func makeEngine(games: [NYTGame] = [.wordle, .connections], rule: UnlockRule = .all) -> UnlockleEngine {
        let engine = UnlockleEngine(
            store: StateStore(defaults: defaults),
            shields: shields,
            scheduler: scheduler,
            calendar: TestClock.calendar,
            clock: { [unowned self] in self.now })
        engine.settings = UnlockleSettings(selectedGames: games, rule: rule, hasOnboarded: true)
        return engine
    }

    let wordle = "Wordle 1,994 3/6\n\n🟩🟩🟩🟩🟩"
    let connections = "Connections\nPuzzle #1,272\n🟨🟨🟨🟨\n🟩🟩🟩🟩\n🟦🟦🟦🟦\n🟪🟪🟪🟪"

    // MARK: Shielding

    func testStartsLocked() {
        let engine = makeEngine()
        XCTAssertTrue(engine.shouldShield)
        XCTAssertTrue(shields.isShielding)
    }

    func testAllRuleUnlocksAfterEveryGame() {
        let engine = makeEngine()
        let first = engine.ingest(wordle)
        XCTAssertEqual(first.message, "Wordle counted. 1 of 2 done.")
        XCTAssertFalse(first.unlockedNow)
        XCTAssertTrue(shields.isShielding)

        let second = engine.ingest(connections)
        XCTAssertEqual(second.message, "Connections counted. Everything's open. Enjoy.")
        XCTAssertTrue(second.unlockedNow)
        XCTAssertFalse(shields.isShielding)
    }

    func testAnyRuleUnlocksAfterOne() {
        let engine = makeEngine(rule: .any)
        let outcome = engine.ingest(connections)
        XCTAssertTrue(outcome.unlockedNow)
        XCTAssertFalse(shields.isShielding)
    }

    func testHonorGame() {
        let engine = makeEngine(games: [.spellingBee], rule: .all)
        XCTAssertTrue(shields.isShielding)
        engine.setHonor(.spellingBee, finished: true)
        XCTAssertFalse(shields.isShielding)
        engine.setHonor(.spellingBee, finished: false)
        XCTAssertTrue(shields.isShielding)
    }

    func testHonorToggleIgnoresVerifiedGames() {
        let engine = makeEngine(games: [.wordle])
        engine.setHonor(.wordle, finished: true)
        XCTAssertEqual(engine.status(for: .wordle), .notDone)
        XCTAssertTrue(shields.isShielding)
    }

    // MARK: Messages

    func testWrongDayMessage() {
        let engine = makeEngine(games: [.mini])
        let outcome = engine.ingest("I solved the 12/3/2026 New York Times Mini Crossword in 0:40!")
        XCTAssertEqual(outcome.kind, .error)
        XCTAssertEqual(outcome.message, "That's yesterday's Mini.")
        XCTAssertEqual(engine.status(for: .mini), .notDone)
    }

    func testOldWordleMessage() {
        let engine = makeEngine()
        let outcome = engine.ingest("Wordle 1,628 4/6")
        XCTAssertEqual(outcome.message, "That's an old Wordle (#1,628). Play today's and share that one.")
    }

    func testJunkMessage() {
        let engine = makeEngine()
        let outcome = engine.ingest("lol")
        XCTAssertEqual(outcome.kind, .error)
        XCTAssertTrue(outcome.message.hasPrefix("Couldn't find a puzzle result"))
    }

    func testAlreadyCounted() {
        let engine = makeEngine()
        engine.ingest(wordle)
        XCTAssertEqual(engine.ingest(wordle).kind, .alreadyCounted)
    }

    func testLossDoesNotCountByDefault() {
        let engine = makeEngine(games: [.wordle])
        let outcome = engine.ingest("Wordle 1,994 X/6")
        XCTAssertEqual(outcome.kind, .notCounted)
        XCTAssertEqual(engine.status(for: .wordle), .failed)
        XCTAssertTrue(shields.isShielding)
    }

    func testLossCountsWhenAllowed() {
        let engine = makeEngine(games: [.wordle])
        var s = engine.settings
        s.lossesCount = true
        engine.settings = s
        let outcome = engine.ingest("Wordle 1,994 X/6")
        XCTAssertEqual(outcome.kind, .counted)
        XCTAssertFalse(shields.isShielding)
    }

    func testWinAfterLossUpgradesStatus() {
        let engine = makeEngine(games: [.connections])
        engine.ingest("Connections\nPuzzle #1,272\n🟨🟩🟨🟨\n🟦🟪🟦🟦\n🟦🟪🟦🟩\n🟦🟪🟩🟩")
        XCTAssertEqual(engine.status(for: .connections), .failed)
        engine.ingest(connections)
        XCTAssertEqual(engine.status(for: .connections), .done)
    }

    func testUnselectedGameIsSavedButDoesNotUnlock() {
        let engine = makeEngine(games: [.wordle])
        let outcome = engine.ingest(connections)
        XCTAssertEqual(outcome.kind, .notCounted)
        XCTAssertEqual(engine.status(for: .connections), .done)
        XCTAssertTrue(shields.isShielding)
    }

    func testTwoResultsInOnePaste() {
        let engine = makeEngine()
        let outcome = engine.ingest(wordle + "\n\n" + connections)
        XCTAssertEqual(outcome.kind, .counted)
        XCTAssertTrue(outcome.unlockedNow)
        XCTAssertTrue(outcome.message.hasSuffix("Everything's open. Enjoy."))
    }

    // MARK: Midnight

    func testMidnightResetRelocks() {
        let engine = makeEngine(rule: .any)
        engine.ingest(wordle)
        XCTAssertFalse(shields.isShielding)

        now = TestClock.date(2026, 12, 5, 0, 0)
        engine.handleDayStart()
        XCTAssertTrue(shields.isShielding)
        XCTAssertEqual(engine.status(for: .wordle), .notDone)
        XCTAssertEqual(engine.store.progress?.dayKey, "2026-12-05")
    }

    func testDayStartMidDayKeepsProgress() {
        // DeviceActivity can fire intervalDidStart right when monitoring
        // begins. That must not wipe what you already did today.
        let engine = makeEngine(rule: .any)
        engine.ingest(wordle)
        now = TestClock.date(2026, 12, 4, 18, 0)
        engine.handleDayStart()
        XCTAssertEqual(engine.status(for: .wordle), .done)
        XCTAssertFalse(shields.isShielding)
    }

    func testStaleProgressIsIgnoredEvenWithoutTheMonitor() {
        let engine = makeEngine(rule: .any)
        engine.ingest(wordle)
        now = TestClock.date(2026, 12, 5, 9, 0)
        XCTAssertEqual(engine.status(for: .wordle), .notDone)
        XCTAssertTrue(engine.shouldShield)
    }

    func testYesterdaysResultAfterMidnightDoesNotCount() {
        let engine = makeEngine(games: [.mini])
        now = TestClock.date(2026, 12, 5, 0, 5)
        let outcome = engine.ingest("I solved the 12/4/2026 New York Times Mini Crossword in 0:40!")
        XCTAssertEqual(outcome.kind, .error)
    }

    // MARK: Emergency

    func testEmergencyOpensForFifteenMinutes() throws {
        let engine = makeEngine()
        let until = try engine.startEmergencyUnlock()
        XCTAssertEqual(until, now.addingTimeInterval(15 * 60))
        XCTAssertFalse(shields.isShielding)
        XCTAssertEqual(scheduler.emergencyWindow?.1, until)

        now = now.addingTimeInterval(15 * 60)
        engine.endEmergencyUnlock()
        XCTAssertTrue(shields.isShielding)
        XCTAssertNil(scheduler.emergencyWindow)
    }

    func testEmergencyExpiresOnRefreshEvenIfMonitorMissedIt() throws {
        let engine = makeEngine()
        try engine.startEmergencyUnlock()
        now = now.addingTimeInterval(16 * 60)
        engine.refreshShields()
        XCTAssertTrue(shields.isShielding)
    }

    func testEmergencyLimitIsTwoPerWeek() throws {
        let engine = makeEngine()
        try engine.startEmergencyUnlock()
        now = now.addingTimeInterval(60 * 60)
        try engine.startEmergencyUnlock()
        now = now.addingTimeInterval(60 * 60)
        XCTAssertThrowsError(try engine.startEmergencyUnlock()) { error in
            guard case EmergencyError.noneLeft(let refill) = error else { return XCTFail() }
            XCTAssertEqual(refill, TestClock.today.addingTimeInterval(EmergencyState.window))
        }
        XCTAssertEqual(engine.emergency.remaining(now: now), 0)

        // Seven days after the first use, you get one back.
        now = TestClock.today.addingTimeInterval(EmergencyState.window + 1)
        XCTAssertEqual(engine.emergency.remaining(now: now), 1)
        XCTAssertNoThrow(try engine.startEmergencyUnlock())
    }

    func testEmergencyRefusedWhileActive() throws {
        let engine = makeEngine()
        try engine.startEmergencyUnlock()
        XCTAssertThrowsError(try engine.startEmergencyUnlock()) { error in
            XCTAssertEqual(error as? EmergencyError, .alreadyActive)
        }
    }

    func testEmergencyRefusedWhenAlreadyOpen() {
        let engine = makeEngine(rule: .any)
        engine.ingest(wordle)
        XCTAssertThrowsError(try engine.startEmergencyUnlock()) { error in
            XCTAssertEqual(error as? EmergencyError, .alreadyOpen)
        }
    }

    func testEmergencyStillWorksIfSchedulingFails() throws {
        scheduler.shouldThrow = true
        let engine = makeEngine()
        try engine.startEmergencyUnlock()
        XCTAssertFalse(shields.isShielding)
    }

    // MARK: Persistence

    func testStatePersistsAcrossEngines() {
        let engine = makeEngine()
        engine.ingest(wordle)
        let other = UnlockleEngine(store: StateStore(defaults: defaults), shields: MockShieldController(),
                                   calendar: TestClock.calendar, clock: { [unowned self] in self.now })
        XCTAssertEqual(other.status(for: .wordle), .done)
        XCTAssertEqual(other.settings.selectedGames, [.wordle, .connections])
    }
}
