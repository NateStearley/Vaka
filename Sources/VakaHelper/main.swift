import Foundation
import IOKit.pwr_mgt
import VakaCore
import Security
import Synchronization
import os

// Runs as root, launched on demand by launchd. Its only power is to stop the Mac
// from sleeping while the Vaka app is connected.

let log = Logger(subsystem: HelperIdentity.machService, category: "helper")

final class Helper: NSObject, NSXPCListenerDelegate, Sendable {
    private static let idleLimit: TimeInterval = 30

    /// Open connections, and whether each has been granted a hold. Merely connecting
    /// does not count: the signature check happens when the first message arrives.
    private let connections = Mutex<[ObjectIdentifier: Bool]>([:])
    private let sleepOverride: SleepOverride

    init(sleepOverride: SleepOverride) {
        self.sleepOverride = sleepOverride
    }

    func start() {
        connections.withLock { _ in sleepOverride.recover() }
        exitIfIdle()
    }

    /// launchd is stopping us: shutdown, or the user turned the helper off.
    func terminate() -> Never {
        connections.withLock { _ in _ = sleepOverride.end() }
        exit(0)
    }

    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
        let id = ObjectIdentifier(connection)
        connections.withLock { $0[id] = false }
        connection.exportedInterface = NSXPCInterface(with: LidHelperProtocol.self)
        connection.exportedObject = Hold { [self] in acquire(id) }
        connection.invalidationHandler = { [self] in release(id) }
        connection.resume()
        return true
    }

    private func acquire(_ id: ObjectIdentifier) -> Bool {
        connections.withLock { open in
            // The client may already have hung up while this message was queued.
            guard open[id] != nil else { return false }
            let held = sleepOverride.begin()
            open[id] = held
            log.notice("Hold requested, sleep disabled: \(held)")
            return held
        }
    }

    private func release(_ id: ObjectIdentifier) {
        connections.withLock { open in
            open[id] = nil
            guard !open.values.contains(true), sleepOverride.end() else { return }
            log.notice("Hold released, sleep allowed")
            // macOS only acts on the lid at the moment it closes. If it is already
            // shut, the Mac would otherwise keep running in a bag.
            if RootDomain.isLidClosed == true, RootDomain.lidCausesSleep {
                sleepNow()
            }
        }
        exitIfIdle()
    }

    private func sleepNow() {
        let port = IOPMFindPowerManagement(mach_port_t(MACH_PORT_NULL))
        guard port != IO_OBJECT_NULL else { return }
        defer { IOServiceClose(port) }
        let result = IOPMSleepSystem(port)
        log.notice("Lid already closed, sleeping now: \(result)")
    }

    /// No reason to keep a root process around; launchd restarts it when needed.
    private func exitIfIdle() {
        DispatchQueue.global().asyncAfter(deadline: .now() + Self.idleLimit) { [self] in
            connections.withLock { if $0.isEmpty { exit(0) } }
        }
    }
}

final class Hold: NSObject, LidHelperProtocol {
    private let acquire: @Sendable () -> Bool
    init(acquire: @escaping @Sendable () -> Bool) { self.acquire = acquire }
    func holdAwake(reply: @escaping @Sendable (Bool) -> Void) { reply(acquire()) }
}

/// The team that signed this helper, so only an app from the same team can use it.
func ownTeamIdentifier() -> String? {
    var code: SecCode?
    var staticCode: SecStaticCode?
    var info: CFDictionary?
    guard SecCodeCopySelf([], &code) == errSecSuccess, let code,
          SecCodeCopyStaticCode(code, [], &staticCode) == errSecSuccess, let staticCode,
          SecCodeCopySigningInformation(
              staticCode, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess
    else { return nil }
    return (info as? [String: Any])?[kSecCodeInfoTeamIdentifier as String] as? String
}

func runPmset(disableSleep: Bool) {
    let process = Process()
    process.executableURL = URL(filePath: "/usr/bin/pmset")
    process.arguments = ["-a", "disablesleep", disableSleep ? "1" : "0"]
    do {
        try process.run()
        process.waitUntilExit()
    } catch {
        log.error("pmset failed: \(error)")
        return
    }
    // powerd applies the change a moment after pmset exits.
    for _ in 0..<20 where RootDomain.isSleepDisabled != disableSleep {
        usleep(50_000)
    }
}

guard getuid() == 0 else {
    print("VakaHelper is started by macOS and is not meant to be run directly.")
    exit(1)
}
guard let team = ownTeamIdentifier() else {
    log.fault("Refusing to run without a team signature")
    exit(0)
}

let helper = Helper(sleepOverride: SleepOverride(
    marker: URL(filePath: "/Library/Application Support/Vaka/sleep-disabled"),
    isSleepDisabled: { RootDomain.isSleepDisabled },
    setSleepDisabled: { runPmset(disableSleep: $0) }
))

signal(SIGTERM, SIG_IGN)
let terminationSource = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .global())
terminationSource.setEventHandler { helper.terminate() }
terminationSource.resume()

helper.start()

let listener = NSXPCListener(machServiceName: HelperIdentity.machService)
listener.setConnectionCodeSigningRequirement(
    "identifier \"\(HelperIdentity.appBundleID)\" and anchor apple generic "
        + "and certificate leaf[subject.OU] = \"\(team)\"")
listener.delegate = helper
listener.resume()
dispatchMain()
