import FamilyControls
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @State private var showingPicker = false
    @State private var pickerSelection = FamilyActivitySelection()
    @State private var emergencyMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                lockedAppsSection
                gamesSection
                ruleSection
                emergencySection
            }
            .navigationTitle("Settings")
            .familyActivityPicker(isPresented: $showingPicker, selection: $pickerSelection)
            .onChange(of: showingPicker) { _, isShowing in
                if !isShowing { model.saveSelection(pickerSelection) }
            }
            .alert("Emergency unlock", isPresented: Binding(
                get: { emergencyMessage != nil },
                set: { if !$0 { emergencyMessage = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(emergencyMessage ?? "")
            }
        }
    }

    // MARK: Sections

    private var lockedAppsSection: some View {
        Section {
            Button {
                pickerSelection = model.selection
                showingPicker = true
            } label: {
                HStack {
                    Label("Choose what to lock", systemImage: "app.badge.checkmark")
                    Spacer()
                    Text(selectionSummary).foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("Locked apps")
        } footer: {
            Text("Pick apps, whole categories, or websites. They stay shut until your puzzles are done.")
        }
    }

    private var gamesSection: some View {
        Section {
            ForEach(NYTGame.allCases) { game in
                Button {
                    model.toggleGame(game)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: game.symbolName)
                            .frame(width: 28)
                            .foregroundStyle(.tint)
                        Text(game.displayName).foregroundStyle(.primary)
                        Spacer()
                        ModeBadge(mode: ParserRegistry.mode(for: game))
                        Image(systemName: model.settings.selectedGames.contains(game) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(model.settings.selectedGames.contains(game) ? Color.accentColor : .secondary)
                    }
                }
            }
        } header: {
            Text("Games that count")
        } footer: {
            Text("Verified games need a shared result. Honor games just need you to tick a box, and we believe you.")
        }
    }

    private var ruleSection: some View {
        Section {
            Picker("Unlock when you finish", selection: Binding(
                get: { model.settings.rule },
                set: { rule in model.update { $0.rule = rule } })) {
                ForEach(UnlockRule.allCases) { Text($0.label).tag($0) }
            }
            Toggle("Losses count", isOn: Binding(
                get: { model.settings.lossesCount },
                set: { on in model.update { $0.lossesCount = on } }))
        } header: {
            Text("Unlock rule")
        } footer: {
            Text("With losses on, a missed Wordle or a busted Connections still opens things up. You played, after all.")
        }
    }

    private var emergencySection: some View {
        Section {
            HoldToConfirmButton(
                title: "Hold for emergency unlock",
                duration: 10,
                isEnabled: model.isLocked && model.emergency.remaining(now: model.now) > 0
            ) {
                emergencyMessage = model.startEmergency()
                    ?? "Everything's open for 15 minutes. Make them count."
            }
        } header: {
            Text("Emergency")
        } footer: {
            Text(emergencyFooter)
        }
    }

    // MARK: Text

    private var selectionSummary: String {
        let s = model.selection
        var parts: [String] = []
        if !s.applicationTokens.isEmpty { parts.append("\(s.applicationTokens.count) apps") }
        if !s.categoryTokens.isEmpty { parts.append("\(s.categoryTokens.count) categories") }
        if !s.webDomainTokens.isEmpty { parts.append("\(s.webDomainTokens.count) sites") }
        return parts.isEmpty ? "None" : parts.joined(separator: ", ")
    }

    private var emergencyFooter: String {
        let left = model.emergency.remaining(now: model.now)
        let base = "Opens everything for 15 minutes. You get 2 a week, and each one comes back 7 days after you use it."
        switch left {
        case 0:
            if let refill = model.emergency.nextRefill(now: model.now) {
                return base + " You're out until \(refill.formatted(date: .abbreviated, time: .shortened))."
            }
            return base + " You're out for now."
        case 1: return base + " You've got 1 left."
        default: return base + " You've got \(left) left."
        }
    }
}

private struct ModeBadge: View {
    let mode: VerificationMode

    var body: some View {
        Text(mode == .verified ? "Verified" : "Honor")
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(.quaternary, in: Capsule())
            .foregroundStyle(.secondary)
    }
}
