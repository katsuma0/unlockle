import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var model: AppModel
    private let tick = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    StatusCard()
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)

                Section {
                    if model.settings.selectedGames.isEmpty {
                        Text("You haven't picked any games yet. Head to Settings and choose what counts.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(model.settings.selectedGames) { game in
                        GameRow(game: game)
                    }
                } header: {
                    Text("Today's puzzles")
                } footer: {
                    Text("For checked games, tap Share when you finish and pick Unlockle. Or copy the result and tap Paste result.")
                }

                Section {
                    Button {
                        model.pasteResult()
                    } label: {
                        Label("Paste result", systemImage: "doc.on.clipboard")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Today")
            .refreshable { model.reload() }
            .onReceive(tick) { _ in model.reload() }
            .alert(item: $model.banner) { outcome in
                Alert(title: Text(title(for: outcome)), message: Text(outcome.message), dismissButton: .default(Text("OK")))
            }
        }
    }

    private func title(for outcome: ShareOutcome) -> String {
        if outcome.unlockedNow { return "You're in" }
        switch outcome.kind {
        case .counted: return "Counted"
        case .alreadyCounted: return "Already counted"
        case .notCounted: return "Didn't count"
        case .error: return "Hmm"
        }
    }
}

extension ShareOutcome: Identifiable {
    var id: String { message }
}

private struct StatusCard: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        let open = !model.isLocked
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: open ? "lock.open.fill" : "lock.fill")
                    .font(.title.weight(.semibold))
                    .foregroundStyle(open ? Color.accentColor : .secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(headline).font(.title2.bold())
                    Text(subline).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            Divider()
            HStack {
                Label(model.settings.rule.label, systemImage: "checklist")
                Spacer()
                Text(model.engine.progressLine())
                    .foregroundStyle(.secondary)
            }
            .font(.footnote)
            if !model.hasSomethingLocked {
                Label("Nothing's locked yet. Pick apps in Settings.", systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(.orange)
            }
        }
        .padding()
        .background(.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.quaternary))
    }

    private var headline: String {
        if model.engine.isUnlockedToday { return "Open for today" }
        if model.emergency.isActive(now: model.now) { return "Emergency unlock" }
        return "Locked"
    }

    private var subline: String {
        if model.engine.isUnlockedToday { return "Nice work. It all locks again at midnight." }
        if let until = model.emergency.activeUntil, model.emergency.isActive(now: model.now) {
            return "Open until \(until.formatted(date: .omitted, time: .shortened)). Then it's back to puzzles."
        }
        return "Finish your puzzles to open your apps."
    }
}

private struct GameRow: View {
    @EnvironmentObject private var model: AppModel
    let game: NYTGame

    var body: some View {
        let status = model.progress.status(for: game)
        let mode = ParserRegistry.mode(for: game)
        HStack(spacing: 12) {
            Image(systemName: game.symbolName)
                .frame(width: 28)
                .foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(game.displayName).font(.body.weight(.medium))
                Text(mode == .verified ? "Verified" : "Honor")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if mode == .honor {
                Toggle("I finished it", isOn: Binding(
                    get: { status == .done },
                    set: { model.setHonor(game, finished: $0) }))
                    .labelsHidden()
            } else {
                StatusPill(status: status)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct StatusPill: View {
    let status: GameStatus

    var body: some View {
        Text(status.label)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }

    private var color: Color {
        switch status {
        case .done: .accentColor
        case .failed: .red
        case .notDone: .secondary
        }
    }
}
