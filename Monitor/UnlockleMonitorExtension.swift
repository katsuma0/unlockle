import DeviceActivity
import Foundation

/// Runs in the background on the system's schedule.
/// - Daily window start (local midnight): wipe yesterday's progress and re-lock.
/// - Emergency window end: the 15 minutes are up, re-lock.
final class UnlockleMonitorExtension: DeviceActivityMonitor {
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        guard activity == .daily else { return }
        // Also fires when monitoring first starts mid-day. handleDayStart only
        // resets when the date really changed, so that's harmless.
        UnlockleEngine.live(withScheduler: false).handleDayStart()
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        if activity == .emergency {
            UnlockleEngine.live(withScheduler: false).endEmergencyUnlock()
        }
    }

    override func intervalWillStartWarning(for activity: DeviceActivityName) {
        super.intervalWillStartWarning(for: activity)
    }
}
