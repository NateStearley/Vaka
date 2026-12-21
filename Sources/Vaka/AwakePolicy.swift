import Foundation

/// What the user has chosen in the panel.
/// New settings must be optional, or data saved by older versions fails to load and resets.
struct AwakeSettings: Codable, Equatable {
    var preventsSystemSleep = true
    var preventsDisplaySleep = false
    var preventsLidSleep = false
    var onlyWhilePluggedIn = false
    var pausesOnLowBattery = true
    var lowBatteryThreshold = 20.0
    /// `nil` means until turned off.
    var durationMinutes: Int?

    /// A Mac with its display on, or running with the lid shut, is awake by definition.
    var impliesSystemAwake: Bool { preventsDisplaySleep || preventsLidSleep }
    var keepsSystemAwake: Bool { preventsSystemSleep || impliesSystemAwake }
}

enum AwakeState: Equatable {
    case off
    /// Turned on, but every kind of sleep is unchecked.
    case nothingSelected
    case waitingForPower
    case lowBattery(percent: Int)
    case active

    init(isOn: Bool, settings: AwakeSettings, power: PowerStatus) {
        if !isOn {
            self = .off
        } else if !settings.keepsSystemAwake {
            self = .nothingSelected
        } else if power.isPluggedIn {
            self = .active
        } else if settings.onlyWhilePluggedIn {
            self = .waitingForPower
        } else if settings.pausesOnLowBattery, let percent = power.batteryPercent,
                  Double(percent) <= settings.lowBatteryThreshold {
            self = .lowBattery(percent: percent)
        } else {
            self = .active
        }
    }

    var title: String {
        switch self {
        case .off: "Normal sleep"
        case .nothingSelected: "Nothing to prevent"
        case .waitingForPower, .lowBattery: "Paused"
        case .active: "Staying awake"
        }
    }
}
