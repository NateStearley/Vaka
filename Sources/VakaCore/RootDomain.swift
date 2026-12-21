import Foundation
import IOKit

/// Read-only view of the kernel's power management state.
public enum RootDomain {
    public static var isSleepDisabled: Bool { flag("SleepDisabled") ?? false }
    /// `nil` on Macs without a lid.
    public static var isLidClosed: Bool? { flag("AppleClamshellState") }
    /// False when macOS is happy to run with the lid shut, such as with an external display.
    public static var lidCausesSleep: Bool { flag("AppleClamshellCausesSleep") ?? false }

    private static func flag(_ key: String) -> Bool? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard service != IO_OBJECT_NULL else { return nil }
        defer { IOObjectRelease(service) }
        return IORegistryEntryCreateCFProperty(service, key as CFString, nil, 0)?
            .takeRetainedValue() as? Bool
    }
}
