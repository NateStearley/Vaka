import Observation
import ServiceManagement

@Observable
final class LoginItem {
    private(set) var isEnabled = SMAppService.mainApp.status == .enabled
    private(set) var error: String?

    func setEnabled(_ enable: Bool) {
        error = nil
        do {
            if enable {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            self.error = error.localizedDescription
        }
        refresh()
    }

    /// The user can also change this in System Settings.
    func refresh() {
        isEnabled = SMAppService.mainApp.status == .enabled
    }
}
