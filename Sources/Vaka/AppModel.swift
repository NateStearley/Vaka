import AppKit
import Observation

/// Combines what the user asked for with the power situation, and applies the result.
@Observable
final class AppModel {
    enum Session: Codable, Equatable {
        case off
        case indefinite
        case until(Date)
    }

    private struct Saved: Codable {
        var settings = AwakeSettings()
        var session = Session.off
    }

    var settings: AwakeSettings {
        didSet {
            if isOn, settings.durationMinutes != oldValue.durationMinutes { startSession() }
            save()
            apply()
        }
    }
    private(set) var session: Session {
        didSet {
            scheduleEnd()
            save()
            apply()
        }
    }
    private(set) var power = PowerStatus.current
    /// False if macOS refused to block sleep, so the panel never claims otherwise.
    private(set) var isApplied = true

    var state: AwakeState { AwakeState(isOn: isOn, settings: settings, power: power) }
    var isOn: Bool {
        get { session != .off }
        set { if newValue { startSession() } else { session = .off } }
    }

    @ObservationIgnored private let blocker = SleepBlocker()
    @ObservationIgnored private var end: Task<Void, Never>?

    init() {
        let saved = UserDefaults.standard.data(forKey: "saved")
            .flatMap { try? JSONDecoder().decode(Saved.self, from: $0) } ?? Saved()
        settings = saved.settings
        session = saved.session
        scheduleEnd()
        apply()
        PowerStatus.onChange { [weak self] in
            self?.power = .current
            self?.apply()
        }
        // macOS can clear the lid switch when the display wakes, such as when the lid opens.
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.apply() }
        }
        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { [blocker] _ in
            MainActor.assumeIsolated { _ = blocker.hold(system: false, display: false, lid: false) }
        }
    }

    private func startSession() {
        session = settings.durationMinutes.map { .until(.now + Double($0) * 60) } ?? .indefinite
    }

    private func scheduleEnd() {
        end?.cancel()
        guard case .until(let date) = session else { return }
        end = Task { [weak self] in
            // The continuous clock keeps counting if the Mac sleeps while paused.
            try? await Task.sleep(for: .seconds(max(0, date.timeIntervalSinceNow)), clock: .continuous)
            if !Task.isCancelled { self?.session = .off }
        }
    }

    private func save() {
        let data = try? JSONEncoder().encode(Saved(settings: settings, session: session))
        UserDefaults.standard.set(data, forKey: "saved")
    }

    private func apply() {
        let isActive = state == .active
        isApplied = blocker.hold(
            system: isActive && settings.keepsSystemAwake,
            display: isActive && settings.preventsDisplaySleep,
            lid: isActive && settings.preventsLidSleep)
    }
}
