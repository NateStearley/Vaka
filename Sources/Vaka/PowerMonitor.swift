import Foundation
import IOKit.ps
import VakaCore

/// Reports charger and battery changes. Lives as long as the app.
final class PowerMonitor {
    private let onChange: (PowerStatus) -> Void

    init(onChange: @escaping (PowerStatus) -> Void) {
        self.onChange = onChange
        let context = Unmanaged.passUnretained(self).toOpaque()
        let source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            let monitor = Unmanaged<PowerMonitor>.fromOpaque(context).takeUnretainedValue()
            // The source is scheduled on the main run loop below.
            MainActor.assumeIsolated { monitor.onChange(PowerMonitor.currentStatus()) }
        }, context)?.takeRetainedValue()
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    }

    static func currentStatus() -> PowerStatus {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else {
            return PowerStatus(isPluggedIn: true, batteryPercent: nil)
        }
        let source = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String?
        return PowerStatus(
            isPluggedIn: source != kIOPMBatteryPowerKey,
            batteryPercent: internalBatteryPercent(in: info))
    }

    private static func internalBatteryPercent(in info: CFTypeRef) -> Int? {
        let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] ?? []
        for source in sources {
            guard let battery = IOPSGetPowerSourceDescription(info, source)?
                    .takeUnretainedValue() as? [String: Any],
                  battery[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let current = battery[kIOPSCurrentCapacityKey] as? Int,
                  let maximum = battery[kIOPSMaxCapacityKey] as? Int, maximum > 0
            else { continue }
            return current * 100 / maximum
        }
        return nil
    }
}
