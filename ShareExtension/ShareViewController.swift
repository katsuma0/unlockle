import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Receives the text you share from a game, runs every parser over it,
/// and clears the shields right here if that's enough to unlock.
final class ShareViewController: UIViewController {
    private let model = ShareModel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

        let host = UIHostingController(rootView: ShareCard(model: model) { [weak self] in self?.finish() })
        host.view.backgroundColor = .clear
        addChild(host)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        host.didMove(toParent: self)

        let items = (extensionContext?.inputItems as? [NSExtensionItem]) ?? []
        Task { @MainActor in
            let text = await SharedTextLoader.text(from: items)
            // No scheduler here: the extension only needs to read state and
            // flip shields. The app owns the DeviceActivity schedules.
            let engine = UnlockleEngine.live(withScheduler: false)
            model.outcome = engine.ingest(text)
        }
    }

    private func finish() {
        extensionContext?.completeRequest(returningItems: nil)
    }
}

@MainActor
final class ShareModel: ObservableObject {
    @Published var outcome: ShareOutcome?
}

enum SharedTextLoader {
    static func text(from items: [NSExtensionItem]) async -> String {
        var pieces: [String] = []
        for item in items {
            if let s = item.attributedContentText?.string, !s.isEmpty { pieces.append(s) }
            for provider in item.attachments ?? [] {
                if let s = await load(provider) { pieces.append(s) }
            }
        }
        return pieces.joined(separator: "\n")
    }

    private static func load(_ provider: NSItemProvider) async -> String? {
        for type in [UTType.plainText, UTType.text, UTType.url] where provider.hasItemConformingToTypeIdentifier(type.identifier) {
            guard let item = try? await provider.loadItem(forTypeIdentifier: type.identifier) else { continue }
            switch item {
            case let s as String: return s
            case let a as NSAttributedString: return a.string
            case let d as Data: return String(data: d, encoding: .utf8)
            case let u as URL: return u.isFileURL ? (try? String(contentsOf: u, encoding: .utf8)) : u.absoluteString
            default: continue
            }
        }
        return nil
    }
}

struct ShareCard: View {
    @ObservedObject var model: ShareModel
    let onDone: () -> Void

    var body: some View {
        VStack {
            Spacer()
            VStack(spacing: 16) {
                if let outcome = model.outcome {
                    Image(systemName: symbol(for: outcome))
                        .font(.system(size: 40, weight: .semibold))
                        .foregroundStyle(color(for: outcome))
                    Text(outcome.message)
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    ProgressView()
                    Text("Checking your result...")
                        .font(.headline)
                }
                Button("Done", action: onDone)
                    .buttonStyle(.borderedProminent)
                    .disabled(model.outcome == nil)
            }
            .padding(24)
            .frame(maxWidth: .infinity)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding()
        }
        .task(id: model.outcome) {
            // Good news closes itself. Bad news waits for you to read it.
            guard let outcome = model.outcome, outcome.kind == .counted else { return }
            try? await Task.sleep(for: .seconds(2.5))
            onDone()
        }
    }

    private func symbol(for outcome: ShareOutcome) -> String {
        if outcome.unlockedNow { return "lock.open.fill" }
        switch outcome.kind {
        case .counted: return "checkmark.circle.fill"
        case .alreadyCounted: return "checkmark.circle"
        case .notCounted: return "minus.circle.fill"
        case .error: return "exclamationmark.triangle.fill"
        }
    }

    private func color(for outcome: ShareOutcome) -> Color {
        switch outcome.kind {
        case .counted, .alreadyCounted: .accentColor
        case .notCounted: .orange
        case .error: .red
        }
    }
}
