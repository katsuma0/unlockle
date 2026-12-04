import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings

extension ManagedSettingsStore.Name {
    /// The one named store the app and every extension share.
    static let unlockle = Self("unlockle")
}

extension DeviceActivityName {
    static let daily = Self("unlockle.daily")
    static let emergency = Self("unlockle.emergency")
}

/// Load and save your picked apps, categories, and sites.
enum SelectionStorage {
    static func load(from store: StateStore) -> FamilyActivitySelection {
        guard let data = store.selectionData,
              let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) else {
            return FamilyActivitySelection()
        }
        return selection
    }

    static func save(_ selection: FamilyActivitySelection, to store: StateStore) {
        store.selectionData = try? JSONEncoder().encode(selection)
    }
}

/// The real thing. Only does anything useful on a device with Screen Time
/// authorization; in the Simulator it quietly does nothing.
final class ManagedShieldController: ShieldController {
    private let settingsStore = ManagedSettingsStore(named: .unlockle)
    private let stateStore: StateStore

    init(stateStore: StateStore) {
        self.stateStore = stateStore
    }

    func applyShields() {
        let selection = SelectionStorage.load(from: stateStore)
        let apps = selection.applicationTokens
        let categories = selection.categoryTokens
        let domains = selection.webDomainTokens

        settingsStore.shield.applications = apps.isEmpty ? nil : apps
        settingsStore.shield.applicationCategories = categories.isEmpty ? nil : .specific(categories)
        settingsStore.shield.webDomains = domains.isEmpty ? nil : domains
        settingsStore.shield.webDomainCategories = categories.isEmpty ? nil : .specific(categories)
    }

    func clearShields() {
        settingsStore.clearAllSettings()
    }
}

final class DeviceActivityScheduler: ActivityScheduler {
    private let center = DeviceActivityCenter()
    private let calendar: Calendar

    init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    func scheduleDailyReset() throws {
        let schedule = DeviceActivitySchedule(
            intervalStart: DateComponents(hour: 0, minute: 0, second: 0),
            intervalEnd: DateComponents(hour: 23, minute: 59, second: 59),
            repeats: true)
        try center.startMonitoring(.daily, during: schedule)
    }

    func scheduleEmergencyRelock(from start: Date, to end: Date) throws {
        let parts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        let schedule = DeviceActivitySchedule(
            intervalStart: calendar.dateComponents(parts, from: start),
            intervalEnd: calendar.dateComponents(parts, from: end),
            repeats: false)
        center.stopMonitoring([.emergency])
        try center.startMonitoring(.emergency, during: schedule)
    }

    func cancelEmergencyRelock() {
        center.stopMonitoring([.emergency])
    }
}

extension UnlockleEngine {
    /// The engine every real target uses: App Group state, real shields.
    static func live(withScheduler: Bool = true) -> UnlockleEngine {
        let store = StateStore()
        return UnlockleEngine(
            store: store,
            shields: ManagedShieldController(stateStore: store),
            scheduler: withScheduler ? DeviceActivityScheduler() : nil)
    }
}
