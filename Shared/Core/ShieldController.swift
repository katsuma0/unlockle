import Foundation

/// Puts shields up or takes them down. The real one talks to
/// ManagedSettingsStore; the mock just remembers, so tests run in the Simulator.
protocol ShieldController: AnyObject {
    func applyShields()
    func clearShields()
}

/// Schedules the DeviceActivity windows the monitor extension reacts to.
protocol ActivityScheduler: AnyObject {
    /// A repeating 00:00 to 23:59 window. Its start is the midnight re-lock.
    func scheduleDailyReset() throws
    /// A one-off window that ends when the emergency unlock does.
    func scheduleEmergencyRelock(from start: Date, to end: Date) throws
    func cancelEmergencyRelock()
}

final class MockShieldController: ShieldController {
    private(set) var isShielding = false
    private(set) var applyCount = 0
    private(set) var clearCount = 0

    init(isShielding: Bool = false) {
        self.isShielding = isShielding
    }

    func applyShields() {
        isShielding = true
        applyCount += 1
    }

    func clearShields() {
        isShielding = false
        clearCount += 1
    }
}

final class MockActivityScheduler: ActivityScheduler {
    private(set) var dailyScheduled = false
    private(set) var emergencyWindow: (Date, Date)?
    var shouldThrow = false

    struct Failure: Error {}

    func scheduleDailyReset() throws {
        if shouldThrow { throw Failure() }
        dailyScheduled = true
    }

    func scheduleEmergencyRelock(from start: Date, to end: Date) throws {
        if shouldThrow { throw Failure() }
        emergencyWindow = (start, end)
    }

    func cancelEmergencyRelock() {
        emergencyWindow = nil
    }
}
