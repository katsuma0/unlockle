import XCTest

final class UnlockRulesTests: XCTestCase {
    func progress(_ pairs: [NYTGame: GameStatus]) -> DayProgress {
        var p = DayProgress(dayKey: "2026-12-04")
        for (g, s) in pairs { p.set(s, for: g) }
        return p
    }

    func testAllNeedsEveryGame() {
        let s = UnlockleSettings(selectedGames: [.wordle, .connections], rule: .all)
        XCTAssertFalse(UnlockRules.isSatisfied(settings: s, progress: progress([:])))
        XCTAssertFalse(UnlockRules.isSatisfied(settings: s, progress: progress([.wordle: .done])))
        XCTAssertTrue(UnlockRules.isSatisfied(settings: s, progress: progress([.wordle: .done, .connections: .done])))
    }

    func testAnyNeedsOne() {
        let s = UnlockleSettings(selectedGames: [.wordle, .connections], rule: .any)
        XCTAssertFalse(UnlockRules.isSatisfied(settings: s, progress: progress([:])))
        XCTAssertTrue(UnlockRules.isSatisfied(settings: s, progress: progress([.connections: .done])))
    }

    func testLossesOnlyCountWhenYouSaySo() {
        var s = UnlockleSettings(selectedGames: [.wordle], rule: .all)
        let p = progress([.wordle: .failed])
        XCTAssertFalse(UnlockRules.isSatisfied(settings: s, progress: p))
        s.lossesCount = true
        XCTAssertTrue(UnlockRules.isSatisfied(settings: s, progress: p))
    }

    func testGamesYouDidNotPickDoNotCount() {
        let s = UnlockleSettings(selectedGames: [.wordle], rule: .any)
        XCTAssertFalse(UnlockRules.isSatisfied(settings: s, progress: progress([.strands: .done])))
    }

    func testNoGamesPickedStaysLocked() {
        let s = UnlockleSettings(selectedGames: [], rule: .any)
        XCTAssertFalse(UnlockRules.isSatisfied(settings: s, progress: progress([.wordle: .done])))
    }

    func testCounts() {
        let s = UnlockleSettings(selectedGames: [.wordle, .connections, .strands], rule: .all)
        XCTAssertEqual(UnlockRules.doneCount(settings: s, progress: progress([.wordle: .done])), 1)
        XCTAssertEqual(UnlockRules.neededCount(settings: s), 3)
        XCTAssertEqual(UnlockRules.neededCount(settings: UnlockleSettings(selectedGames: [.wordle, .mini], rule: .any)), 1)
    }
}
