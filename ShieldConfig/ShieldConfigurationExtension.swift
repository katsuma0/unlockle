import ManagedSettings
import ManagedSettingsUI
import UIKit

/// The screen you see when you open a locked app.
/// Heads up: a shield's buttons can't open Unlockle (Apple doesn't allow it),
/// so the only button just closes the shield.
final class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        Self.lockScreen
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        Self.lockScreen
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        Self.lockScreen
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        Self.lockScreen
    }

    private static var lockScreen: ShieldConfiguration {
        let teal = UIColor(red: 0.18, green: 0.64, blue: 0.55, alpha: 1)
        return ShieldConfiguration(
            backgroundBlurStyle: .systemThickMaterial,
            backgroundColor: nil,
            icon: UIImage(systemName: "lock.fill")?.withTintColor(teal, renderingMode: .alwaysOriginal),
            title: ShieldConfiguration.Label(text: "Locked.", color: .label),
            subtitle: ShieldConfiguration.Label(
                text: "Solve today's puzzles in Unlockle to open this.",
                color: .secondaryLabel),
            primaryButtonLabel: ShieldConfiguration.Label(text: "Close", color: .white),
            primaryButtonBackgroundColor: teal,
            secondaryButtonLabel: nil)
    }
}
