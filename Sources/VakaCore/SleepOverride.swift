import Foundation

/// Turns the system-wide "never sleep" setting on and off without clobbering a
/// value someone else set.
///
/// The setting outlives processes and reboots, so a marker file records that
/// Vaka is the one that turned it on. `recover()` uses it to clean up after a crash.
public struct SleepOverride: Sendable {
    private let marker: URL
    private let isSleepDisabled: @Sendable () -> Bool
    private let setSleepDisabled: @Sendable (Bool) -> Void

    public init(
        marker: URL,
        isSleepDisabled: @escaping @Sendable () -> Bool,
        setSleepDisabled: @escaping @Sendable (Bool) -> Void
    ) {
        self.marker = marker
        self.isSleepDisabled = isSleepDisabled
        self.setSleepDisabled = setSleepDisabled
    }

    private var isOurs: Bool { FileManager.default.fileExists(atPath: marker.path) }

    /// Returns whether sleep is now really disabled.
    public func begin() -> Bool {
        if isSleepDisabled() { return true }
        do {
            // Written first: a crash between the two steps must still be recoverable.
            try FileManager.default.createDirectory(
                at: marker.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: marker)
        } catch {
            return false
        }
        setSleepDisabled(true)
        if isSleepDisabled() { return true }
        end()
        return false
    }

    /// Returns whether this call gave sleep back.
    @discardableResult
    public func end() -> Bool {
        guard isOurs else { return false }
        setSleepDisabled(false)
        // Keep the marker if the change did not take, so the next launch retries.
        guard !isSleepDisabled() else { return false }
        try? FileManager.default.removeItem(at: marker)
        return true
    }

    /// Undoes an override left behind by a crash or power loss.
    public func recover() { end() }
}
