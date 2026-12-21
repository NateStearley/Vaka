import Foundation
import VakaCore
import Testing

struct AwakePolicyTests {
    let now = Date(timeIntervalSince1970: 1_000_000)

    func state(
        session: AwakeSession = .indefinite, pluggedIn: Bool = true, percent: Int? = 80,
        _ configure: (inout AwakeSettings) -> Void = { _ in }
    ) -> AwakeState {
        var settings = AwakeSettings()
        configure(&settings)
        return AwakeState(
            session: session, settings: settings,
            power: PowerStatus(isPluggedIn: pluggedIn, batteryPercent: percent), now: now)
    }

    @Test func offMeansOff() {
        #expect(state(session: .off) == .off)
    }

    @Test func timedSessionEndsAtItsEndTime() {
        #expect(state(session: .until(now.addingTimeInterval(1))) == .active(.system))
        #expect(state(session: .until(now)) == .off)
    }

    @Test func nothingChecked() {
        #expect(state { $0.preventsSystemSleep = false } == .nothingSelected)
    }

    @Test func displayAndLidEachKeepTheSystemAwake() {
        #expect(state { $0.preventsSystemSleep = false; $0.preventsDisplaySleep = true }
            == .active([.system, .display]))
        #expect(state { $0.preventsSystemSleep = false; $0.preventsLidSleep = true }
            == .active([.system, .lid]))
    }

    @Test func onlyWhilePluggedIn() {
        #expect(state(pluggedIn: false) { $0.onlyWhilePluggedIn = true } == .paused(.notPluggedIn))
        #expect(state(pluggedIn: true) { $0.onlyWhilePluggedIn = true } == .active(.system))
    }

    @Test(arguments: [(21, false), (20, true), (3, true)])
    func lowBatteryPausesAtTheThreshold(percent: Int, pauses: Bool) {
        let expected: AwakeState = pauses ? .paused(.lowBattery(percent: percent)) : .active(.system)
        #expect(state(pluggedIn: false, percent: percent) == expected)
    }

    @Test func lowBatteryIsIgnoredWhilePluggedInOrWhenUnchecked() {
        #expect(state(pluggedIn: true, percent: 5) == .active(.system))
        #expect(state(pluggedIn: false, percent: 5) { $0.pausesOnLowBattery = false } == .active(.system))
    }

    @Test func pausedHoldsNothing() {
        #expect(state(pluggedIn: false, percent: 5) { $0.preventsLidSleep = true }.blocks.isEmpty)
    }
}
