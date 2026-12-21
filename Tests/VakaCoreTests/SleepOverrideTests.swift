import Foundation
import VakaCore
import Synchronization
import Testing

/// Stands in for the system-wide setting, which survives crashes and relaunches.
final class FakeSystem: Sendable {
    let disabled = Mutex(false)
    let ignoresChanges: Bool
    let marker = FileManager.default.temporaryDirectory
        .appending(path: "vaka-\(UUID().uuidString)/marker")

    init(disabled: Bool = false, ignoresChanges: Bool = false) {
        self.disabled.withLock { $0 = disabled }
        self.ignoresChanges = ignoresChanges
    }

    var isDisabled: Bool { disabled.withLock { $0 } }
    var hasMarker: Bool { FileManager.default.fileExists(atPath: marker.path) }

    func makeOverride() -> SleepOverride {
        SleepOverride(
            marker: marker,
            isSleepDisabled: { self.isDisabled },
            setSleepDisabled: { new in if !self.ignoresChanges { self.disabled.withLock { $0 = new } } })
    }
}

struct SleepOverrideTests {
    @Test func beginAndEndRoundTrip() {
        let system = FakeSystem()
        let override = system.makeOverride()
        #expect(override.begin())
        #expect(system.isDisabled)
        #expect(override.end())
        #expect(!system.isDisabled)
        #expect(!system.hasMarker)
    }

    @Test func recoversAfterACrash() {
        let system = FakeSystem()
        _ = system.makeOverride().begin()
        system.makeOverride().recover()   // a new process
        #expect(!system.isDisabled)
    }

    @Test func leavesSomeoneElsesSettingAlone() {
        let system = FakeSystem(disabled: true)
        let override = system.makeOverride()
        #expect(override.begin())
        #expect(!override.end())
        override.recover()
        #expect(system.isDisabled)
    }

    @Test func reportsFailureWhenTheChangeDoesNotTake() {
        let system = FakeSystem(ignoresChanges: true)
        #expect(!system.makeOverride().begin())
        #expect(!system.hasMarker)
    }
}
