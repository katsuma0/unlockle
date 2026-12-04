import FamilyControls
import Foundation
import SwiftUI
import UIKit

@MainActor
final class AppModel: ObservableObject {
    let engine: UnlockleEngine

    @Published private(set) var settings = UnlockleSettings()
    @Published private(set) var progress = DayProgress(dayKey: "")
    @Published private(set) var emergency = EmergencyState()
    @Published private(set) var isLocked = true
    @Published private(set) var authorization: AuthorizationStatus = .notDetermined
    @Published var selection = FamilyActivitySelection()
    @Published var banner: ShareOutcome?
    @Published var authError: String?

    init(engine: UnlockleEngine = .live()) {
        self.engine = engine
        selection = SelectionStorage.load(from: engine.store)
        authorization = AuthorizationCenter.shared.authorizationStatus
        reload()
    }

    /// Re-reads shared state. The share extension and monitor may have
    /// changed things while you were away.
    func reload() {
        engine.handleDayStart()
        settings = engine.settings
        progress = engine.progress
        emergency = engine.emergency
        isLocked = engine.shouldShield
        authorization = AuthorizationCenter.shared.authorizationStatus
    }

    var now: Date { engine.now }

    var hasSomethingLocked: Bool {
        !selection.applicationTokens.isEmpty || !selection.categoryTokens.isEmpty || !selection.webDomainTokens.isEmpty
    }

    // MARK: Onboarding

    func requestAuthorization() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            authError = nil
            finishOnboarding()
        } catch {
            authError = "Screen Time access didn't go through. Unlockle can't lock anything without it. Give it another try?"
        }
        authorization = AuthorizationCenter.shared.authorizationStatus
    }

    func finishOnboarding() {
        update { $0.hasOnboarded = true }
        try? engine.scheduler?.scheduleDailyReset()
    }

    // MARK: Edits

    func update(_ change: (inout UnlockleSettings) -> Void) {
        var s = engine.settings
        change(&s)
        engine.settings = s
        reload()
    }

    func toggleGame(_ game: NYTGame) {
        update { s in
            if let i = s.selectedGames.firstIndex(of: game) {
                s.selectedGames.remove(at: i)
            } else {
                s.selectedGames.append(game)
                s.selectedGames.sort { a, b in
                    NYTGame.allCases.firstIndex(of: a)! < NYTGame.allCases.firstIndex(of: b)!
                }
            }
        }
    }

    func saveSelection(_ newValue: FamilyActivitySelection) {
        selection = newValue
        SelectionStorage.save(newValue, to: engine.store)
        engine.refreshShields()
        reload()
    }

    func setHonor(_ game: NYTGame, finished: Bool) {
        engine.setHonor(game, finished: finished)
        reload()
    }

    func pasteResult() {
        guard let text = UIPasteboard.general.string, !text.isEmpty else {
            banner = ShareOutcome(kind: .error,
                                  message: "Your clipboard's empty. Copy the result from the game first.",
                                  unlockedNow: false)
            return
        }
        banner = engine.ingest(text)
        reload()
    }

    /// Returns an error message, or nil if it worked.
    func startEmergency() -> String? {
        defer { reload() }
        do {
            try engine.startEmergencyUnlock()
            return nil
        } catch let error as EmergencyError {
            return error.message
        } catch {
            return "Something went sideways. Try again."
        }
    }
}
