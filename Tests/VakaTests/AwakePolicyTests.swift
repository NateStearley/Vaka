import Testing
@testable import Vaka

struct AwakePolicyTests {
    func state(
        isOn: Bool = true, pluggedIn: Bool = false, percent: Int? = 80,
        _ configure: (inout AwakeSettings) -> Void = { _ in }
    ) -> AwakeState {
        var settings = AwakeSettings()
        configure(&settings)
        return AwakeState(
            isOn: isOn, settings: settings,
            power: PowerStatus(isPluggedIn: pluggedIn, batteryPercent: percent))
    }

    @Test func offWinsOverEverything() {
        #expect(state(isOn: false, percent: 5) { $0.onlyWhilePluggedIn = true } == .off)
    }

    @Test func nothingChecked() {
        #expect(state { $0.preventsSystemSleep = false } == .nothingSelected)
    }

    @Test func displayAndLidEachKeepTheSystemAwake() {
        #expect(state { $0.preventsSystemSleep = false; $0.preventsDisplaySleep = true } == .active)
        #expect(state { $0.preventsSystemSleep = false; $0.preventsLidSleep = true } == .active)
    }

    @Test func onlyWhilePluggedIn() {
        #expect(state(pluggedIn: false) { $0.onlyWhilePluggedIn = true } == .waitingForPower)
        #expect(state(pluggedIn: true) { $0.onlyWhilePluggedIn = true } == .active)
    }

    @Test(arguments: [(21, AwakeState.active), (20, .lowBattery(percent: 20)), (3, .lowBattery(percent: 3))])
    func lowBatteryPausesAtTheThreshold(percent: Int, expected: AwakeState) {
        #expect(state(percent: percent) == expected)
    }

    @Test func lowBatteryIsIgnoredWhilePluggedInOrUnchecked() {
        #expect(state(pluggedIn: true, percent: 5) == .active)
        #expect(state(percent: 5) { $0.pausesOnLowBattery = false } == .active)
    }

    @Test func macWithoutBatteryStaysAwake() {
        #expect(state(pluggedIn: true, percent: nil) == .active)
    }
}
