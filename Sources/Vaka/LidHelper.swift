import Foundation
import VakaCore
import Observation
import ServiceManagement
import os

/// Installs the root helper and holds it open while the lid should be ignored.
@Observable
final class LidHelper {
    enum Status: Equatable {
        case notInstalled
        case needsApproval
        case ready
        case failed(String)
    }

    private(set) var status: Status = .notInstalled
    /// True once the helper has confirmed that closing the lid will not cause sleep.
    private(set) var isHolding = false

    var isWanted = false {
        didSet { if isWanted != oldValue { sync() } }
    }

    @ObservationIgnored private let service = SMAppService.daemon(plistName: HelperIdentity.plistName)
    @ObservationIgnored private var connection: NSXPCConnection?
    @ObservationIgnored private var approvalCheck: Task<Void, Never>?
    @ObservationIgnored private let log = Logger(subsystem: HelperIdentity.appBundleID, category: "lid")

    init() {
        updateStatus()
    }

    func install() {
        updateStatus()
        guard status != .ready else { return sync() }
        do {
            try service.register()
            updateStatus()
        } catch {
            // Registering throws while approval is pending, which is not a failure.
            updateStatus()
            if status != .needsApproval {
                log.error("Could not register helper: \(error)")
                status = .failed(error.localizedDescription)
            }
        }
        sync()
    }

    func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    private func updateStatus() {
        switch service.status {
        case .enabled: status = .ready
        case .requiresApproval:
            status = .needsApproval
            waitForApproval()
        case .notRegistered, .notFound: status = .notInstalled
        @unknown default: status = .notInstalled
        }
    }

    /// macOS does not announce approval, so check while it is outstanding.
    private func waitForApproval() {
        guard approvalCheck == nil else { return }
        approvalCheck = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2))
                guard let self else { return }
                if service.status != .requiresApproval {
                    approvalCheck = nil
                    updateStatus()
                    sync()
                    return
                }
            }
        }
    }

    private func sync() {
        if isWanted, status == .ready {
            if connection == nil { connect() }
        } else {
            // Hanging up is how the helper is told to let the Mac sleep again.
            let old = connection
            connection = nil
            isHolding = false
            old?.invalidate()
        }
    }

    private func connect() {
        let new = NSXPCConnection(machServiceName: HelperIdentity.machService, options: .privileged)
        let id = ObjectIdentifier(new)
        new.remoteObjectInterface = NSXPCInterface(with: LidHelperProtocol.self)
        // XPC calls these on its own queue.
        new.interruptionHandler = { @Sendable [weak self] in
            Task { @MainActor in self?.helperRestarted(id) }
        }
        new.invalidationHandler = { @Sendable [weak self] in
            Task { @MainActor in self?.connectionFailed(id, "The helper is not available.") }
        }
        connection = new
        new.resume()
        requestHold()
    }

    private func requestHold() {
        guard let connection else { return }
        let id = ObjectIdentifier(connection)
        let proxy = connection.remoteObjectProxyWithErrorHandler { @Sendable [weak self] error in
            let message = error.localizedDescription
            Task { @MainActor in self?.connectionFailed(id, message) }
        }
        (proxy as? any LidHelperProtocol)?.holdAwake { @Sendable [weak self] held in
            Task { @MainActor in self?.holdAnswered(id, held) }
        }
    }

    private func isCurrent(_ id: ObjectIdentifier) -> Bool {
        connection.map { ObjectIdentifier($0) } == id
    }

    private func holdAnswered(_ id: ObjectIdentifier, _ held: Bool) {
        guard isCurrent(id) else { return }
        if held {
            isHolding = true
        } else {
            connectionFailed(id, "macOS did not accept the change.")
        }
    }

    private func helperRestarted(_ id: ObjectIdentifier) {
        guard isCurrent(id), isHolding else { return }
        isHolding = false
        requestHold()
    }

    private func connectionFailed(_ id: ObjectIdentifier, _ message: String) {
        guard isCurrent(id) else { return }
        log.error("Lid helper failed: \(message)")
        let old = connection
        connection = nil
        isHolding = false
        old?.invalidate()
        updateStatus()
        if status == .ready { status = .failed(message) }
    }
}
