import Foundation
import IOKit.pwr_mgt
import VakaCore
import os

/// Holds the public macOS power assertions. macOS drops them if the app exits.
final class SleepAssertions {
    private var held: [String: IOPMAssertionID] = [:]
    private let log = Logger(subsystem: HelperIdentity.appBundleID, category: "assertions")

    func hold(_ blocks: SleepBlocks) {
        set(kIOPMAssertPreventUserIdleSystemSleep, held: blocks.contains(.system))
        set(kIOPMAssertPreventUserIdleDisplaySleep, held: blocks.contains(.display))
    }

    private func set(_ type: String, held shouldHold: Bool) {
        if shouldHold, held[type] == nil {
            var id = IOPMAssertionID(kIOPMNullAssertionID)
            let result = IOPMAssertionCreateWithName(
                type as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn),
                "Vaka is keeping this Mac awake" as CFString, &id)
            if result == kIOReturnSuccess {
                held[type] = id
            } else {
                log.error("Could not create \(type, privacy: .public): \(result)")
            }
        } else if !shouldHold, let id = held.removeValue(forKey: type) {
            IOPMAssertionRelease(id)
        }
    }
}
