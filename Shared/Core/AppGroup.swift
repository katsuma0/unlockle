import Foundation

enum AppGroup {
    /// Read from Info.plist (`UnlockleAppGroup`), which is filled in from the
    /// `UNLOCKLE_APP_GROUP` build setting in project.yml.
    static var identifier: String {
        if let id = Bundle.main.object(forInfoDictionaryKey: "UnlockleAppGroup") as? String,
           !id.isEmpty, !id.contains("$(") {
            return id
        }
        return "group.com.example.unlockle"
    }

    static var defaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }
}
