import Foundation
import IOKit.ps
import notify

struct PowerStatus {
    var isPluggedIn: Bool
    /// `nil` on Macs without a battery.
    var batteryPercent: Int?

    static var current: PowerStatus {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else {
            return PowerStatus(isPluggedIn: false)
        }
        let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] ?? []
        let battery = sources
            .compactMap { IOPSGetPowerSourceDescription(info, $0)?.takeUnretainedValue() as? [String: Any] }
            .first { $0[kIOPSTypeKey] as? String == kIOPSInternalBatteryType }
        return PowerStatus(
            isPluggedIn: IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String? == kIOPMACPowerKey,
            // macOS reports internal batteries as a percentage.
            batteryPercent: battery?[kIOPSCurrentCapacityKey] as? Int)
    }

    /// Calls back on the main queue whenever the charger or battery level changes.
    static func onChange(_ handler: @escaping () -> Void) {
        var token: Int32 = 0
        notify_register_dispatch(kIOPSNotifyAnyPowerSource, &token, .main) { _ in handler() }
    }
}
