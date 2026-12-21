import Foundation
import IOKit.pwr_mgt

/// The only place that changes how the Mac sleeps.
final class SleepBlocker {
    private var assertions: [String: IOPMAssertionID] = [:]
    private let powerManagement = IOPMFindPowerManagement(mach_port_t(MACH_PORT_NULL))
    /// Saved, so the next launch clears a lid setting left behind by a force-quit, but never another app's.
    private var isLidHeld: Bool {
        get { UserDefaults.standard.bool(forKey: "isLidHeld") }
        set { UserDefaults.standard.set(newValue, forKey: "isLidHeld") }
    }

    /// Returns false if macOS refused any part of it.
    func hold(system: Bool, display: Bool, lid: Bool) -> Bool {
        let results = [
            holdAssertion(kIOPMAssertPreventUserIdleSystemSleep, system),
            holdAssertion(kIOPMAssertPreventUserIdleDisplaySleep, display),
            holdLid(lid),
        ]
        return !results.contains(false)
    }

    /// macOS drops these by itself when the app exits.
    private func holdAssertion(_ type: String, _ isHeld: Bool) -> Bool {
        if isHeld, assertions[type] == nil {
            var id = IOPMAssertionID(kIOPMNullAssertionID)
            guard IOPMAssertionCreateWithName(
                type as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn),
                "Vaka is keeping this Mac awake" as CFString, &id) == kIOReturnSuccess
            else { return false }
            assertions[type] = id
        } else if !isHeld, let id = assertions.removeValue(forKey: type) {
            IOPMAssertionRelease(id)
        }
        return true
    }

    /// One switch shared by the whole Mac, so repeat "on" in case something else cleared it,
    /// but send "off" only once to avoid clearing another app's.
    // shortcut: a force-quit leaves this on until Vaka reopens or the Mac restarts; the only
    // fix is a root helper, which the Mac App Store forbids.
    private func holdLid(_ isHeld: Bool) -> Bool {
        guard isHeld || isLidHeld else { return true }
        var input: UInt64 = isHeld ? 1 : 0
        guard IOConnectCallScalarMethod(
            powerManagement, UInt32(kPMSetClamshellSleepState), &input, 1, nil, nil) == kIOReturnSuccess
        else { return false }
        isLidHeld = isHeld
        return true
    }
}
