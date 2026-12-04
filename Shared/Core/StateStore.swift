import Foundation

/// Codable state in the App Group's UserDefaults. The app and every extension
/// read and write through this, so there's one source of truth.
final class StateStore {
    enum Key {
        static let settings = "unlockle.settings"
        static let progress = "unlockle.progress"
        static let emergency = "unlockle.emergency"
        static let selection = "unlockle.selection"
    }

    let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults = AppGroup.defaults) {
        self.defaults = defaults
    }

    var settings: UnlockleSettings {
        get { load(Key.settings) ?? UnlockleSettings() }
        set { save(newValue, Key.settings) }
    }

    var progress: DayProgress? {
        get { load(Key.progress) }
        set { save(newValue, Key.progress) }
    }

    var emergency: EmergencyState {
        get { load(Key.emergency) ?? EmergencyState() }
        set { save(newValue, Key.emergency) }
    }

    /// Raw `FamilyActivitySelection` bytes. Core code never looks inside.
    var selectionData: Data? {
        get { defaults.data(forKey: Key.selection) }
        set { defaults.set(newValue, forKey: Key.selection) }
    }

    private func load<T: Decodable>(_ key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? decoder.decode(T.self, from: data)
    }

    private func save<T: Encodable>(_ value: T?, _ key: String) {
        guard let value, let data = try? encoder.encode(value) else {
            defaults.removeObject(forKey: key)
            return
        }
        defaults.set(data, forKey: key)
    }
}
