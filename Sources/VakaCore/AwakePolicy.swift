import Foundation

/// What the user has asked for in the panel.
public struct AwakeSettings: Equatable, Sendable {
    public static let thresholdRange = 5...50

    public var preventsSystemSleep = true
    public var preventsDisplaySleep = false
    public var preventsLidSleep = false
    public var onlyWhilePluggedIn = false
    public var pausesOnLowBattery = true
    public var lowBatteryThreshold = 20

    public init() {}

    /// macOS never idles to sleep while the display is on, and the lid override
    /// blocks every kind of sleep, so either choice also keeps the system awake.
    public var systemSleepIsImplied: Bool { preventsDisplaySleep || preventsLidSleep }

    public var blocks: SleepBlocks {
        var blocks: SleepBlocks = []
        if preventsSystemSleep || systemSleepIsImplied { blocks.insert(.system) }
        if preventsDisplaySleep { blocks.insert(.display) }
        if preventsLidSleep { blocks.insert(.lid) }
        return blocks
    }
}

/// The kinds of sleep being held off.
public struct SleepBlocks: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    public static let system = SleepBlocks(rawValue: 1 << 0)
    public static let display = SleepBlocks(rawValue: 1 << 1)
    public static let lid = SleepBlocks(rawValue: 1 << 2)
}

public struct PowerStatus: Equatable, Sendable {
    public var isPluggedIn: Bool
    /// `nil` on Macs without a battery.
    public var batteryPercent: Int?

    public init(isPluggedIn: Bool, batteryPercent: Int?) {
        self.isPluggedIn = isPluggedIn
        self.batteryPercent = batteryPercent
    }
}

public enum AwakeSession: Equatable, Sendable {
    case off
    case indefinite
    case until(Date)

    public func hasExpired(at now: Date) -> Bool {
        if case .until(let end) = self { end <= now } else { false }
    }
}

public enum AwakeState: Equatable, Sendable {
    case off
    /// Turned on, but every kind of sleep is unchecked.
    case nothingSelected
    case paused(PauseReason)
    case active(SleepBlocks)

    public enum PauseReason: Equatable, Sendable {
        case notPluggedIn
        case lowBattery(percent: Int)
    }

    public init(session: AwakeSession, settings: AwakeSettings, power: PowerStatus, now: Date) {
        guard session != .off, !session.hasExpired(at: now) else {
            self = .off
            return
        }
        guard !settings.blocks.isEmpty else {
            self = .nothingSelected
            return
        }
        if !power.isPluggedIn {
            if settings.onlyWhilePluggedIn {
                self = .paused(.notPluggedIn)
                return
            }
            if settings.pausesOnLowBattery, let percent = power.batteryPercent,
               percent <= settings.lowBatteryThreshold {
                self = .paused(.lowBattery(percent: percent))
                return
            }
        }
        self = .active(settings.blocks)
    }

    public var blocks: SleepBlocks {
        if case .active(let blocks) = self { blocks } else { [] }
    }
}
