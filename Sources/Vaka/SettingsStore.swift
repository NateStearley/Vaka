import Foundation
import VakaCore

struct SettingsStore {
    private enum Key {
        static let system = "preventsSystemSleep"
        static let display = "preventsDisplaySleep"
        static let lid = "preventsLidSleep"
        static let pluggedIn = "onlyWhilePluggedIn"
        static let lowBattery = "pausesOnLowBattery"
        static let threshold = "lowBatteryThreshold"
        static let duration = "durationMinutes"
        static let isOn = "isOn"
        static let endDate = "endDate"
    }

    private let defaults = UserDefaults.standard

    init() {
        let initial = AwakeSettings()
        defaults.register(defaults: [
            Key.system: initial.preventsSystemSleep,
            Key.display: initial.preventsDisplaySleep,
            Key.lid: initial.preventsLidSleep,
            Key.pluggedIn: initial.onlyWhilePluggedIn,
            Key.lowBattery: initial.pausesOnLowBattery,
            Key.threshold: initial.lowBatteryThreshold,
        ])
    }

    func loadSettings() -> AwakeSettings {
        var settings = AwakeSettings()
        settings.preventsSystemSleep = defaults.bool(forKey: Key.system)
        settings.preventsDisplaySleep = defaults.bool(forKey: Key.display)
        settings.preventsLidSleep = defaults.bool(forKey: Key.lid)
        settings.onlyWhilePluggedIn = defaults.bool(forKey: Key.pluggedIn)
        settings.pausesOnLowBattery = defaults.bool(forKey: Key.lowBattery)
        let range = AwakeSettings.thresholdRange
        settings.lowBatteryThreshold = min(
            max(defaults.integer(forKey: Key.threshold), range.lowerBound), range.upperBound)
        return settings
    }

    func save(_ settings: AwakeSettings) {
        defaults.set(settings.preventsSystemSleep, forKey: Key.system)
        defaults.set(settings.preventsDisplaySleep, forKey: Key.display)
        defaults.set(settings.preventsLidSleep, forKey: Key.lid)
        defaults.set(settings.onlyWhilePluggedIn, forKey: Key.pluggedIn)
        defaults.set(settings.pausesOnLowBattery, forKey: Key.lowBattery)
        defaults.set(settings.lowBatteryThreshold, forKey: Key.threshold)
    }

    func loadDuration() -> AwakeDuration {
        AwakeDuration(rawValue: defaults.integer(forKey: Key.duration)) ?? .untilTurnedOff
    }

    func save(_ duration: AwakeDuration) {
        defaults.set(duration.rawValue, forKey: Key.duration)
    }

    /// A session survives a relaunch, unless its time ran out in the meantime.
    func loadSession() -> AwakeSession {
        guard defaults.bool(forKey: Key.isOn) else { return .off }
        guard let end = defaults.object(forKey: Key.endDate) as? Date else { return .indefinite }
        return end > .now ? .until(end) : .off
    }

    func save(_ session: AwakeSession) {
        defaults.set(session != .off, forKey: Key.isOn)
        if case .until(let end) = session {
            defaults.set(end, forKey: Key.endDate)
        } else {
            defaults.removeObject(forKey: Key.endDate)
        }
    }
}
