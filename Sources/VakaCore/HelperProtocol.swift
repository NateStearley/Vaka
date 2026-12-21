import Foundation

public enum HelperIdentity {
    public static let appBundleID = "dev.vaka.app"
    public static let machService = "dev.vaka.helper"
    public static let plistName = "dev.vaka.helper.plist"
}

/// The app's whole vocabulary with the root helper.
///
/// There is deliberately no "stop" message: the hold lasts exactly as long as the
/// connection, so quitting, crashing or being killed all let the Mac sleep again.
@objc public protocol LidHelperProtocol {
    func holdAwake(reply: @escaping @Sendable (Bool) -> Void)
}
