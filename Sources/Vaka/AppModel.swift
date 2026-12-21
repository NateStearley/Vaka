import Foundation
import VakaCore
import Observation

/// Combines what the user asked for with the power situation, and applies the result.
@Observable
final class AppModel {
    var settings: AwakeSettings {
        didSet {
            guard settings != oldValue else { return }
            store.save(settings)
            refresh()
        }
    }
    /// How long the next session lasts. Changing it mid-session restarts the clock.
    var duration: AwakeDuration {
        didSet {
            guard duration != oldValue else { return }
            store.save(duration)
            if isOn { startSession() }
        }
    }

    private(set) var session: AwakeSession
    private(set) var power: PowerStatus
    private(set) var state: AwakeState = .off

    let lidHelper = LidHelper()
    let loginItem = LoginItem()
    let hasLid = RootDomain.isLidClosed != nil
    var hasBattery: Bool { power.batteryPercent != nil }

    @ObservationIgnored private let store = SettingsStore()
    @ObservationIgnored private let assertions = SleepAssertions()
    @ObservationIgnored private var powerMonitor: PowerMonitor?
    @ObservationIgnored private var expiry: Task<Void, Never>?

    init() {
        settings = store.loadSettings()
        duration = store.loadDuration()
        session = store.loadSession()
        power = PowerMonitor.currentStatus()
        if !hasLid { settings.preventsLidSleep = false }
        powerMonitor = PowerMonitor { [weak self] status in
            self?.power = status
            self?.refresh()
        }
        scheduleExpiry()
        refresh()
    }

    var isOn: Bool {
        get { session != .off }
        set { newValue ? startSession() : setSession(.off) }
    }

    func setPreventsLidSleep(_ isOn: Bool) {
        settings.preventsLidSleep = isOn
        if isOn { lidHelper.install() }
    }

    private func startSession() {
        setSession(duration.seconds.map { .until(Date.now.addingTimeInterval($0)) } ?? .indefinite)
    }

    private func setSession(_ new: AwakeSession) {
        session = new
        store.save(new)
        scheduleExpiry()
        refresh()
    }

    private func scheduleExpiry() {
        expiry?.cancel()
        guard case .until(let end) = session else { return }
        expiry = Task { [weak self] in
            // The continuous clock keeps counting if the Mac sleeps while paused.
            try? await Task.sleep(for: .seconds(max(0, end.timeIntervalSinceNow)), clock: .continuous)
            guard !Task.isCancelled else { return }
            self?.setSession(.off)
        }
    }

    private func refresh() {
        state = AwakeState(session: session, settings: settings, power: power, now: .now)
        assertions.hold(state.blocks)
        lidHelper.isWanted = state.blocks.contains(.lid)
    }
}

enum AwakeDuration: Int, CaseIterable, Identifiable {
    case untilTurnedOff = 0
    case minutes30 = 30
    case hour1 = 60
    case hours2 = 120
    case hours4 = 240
    case hours8 = 480

    var id: Self { self }
    var seconds: TimeInterval? { self == .untilTurnedOff ? nil : TimeInterval(rawValue * 60) }

    var title: String {
        switch self {
        case .untilTurnedOff: "Until I turn it off"
        case .minutes30: "30 minutes"
        case .hour1: "1 hour"
        case .hours2: "2 hours"
        case .hours4: "4 hours"
        case .hours8: "8 hours"
        }
    }
}
