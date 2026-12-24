import ServiceManagement

/// Launch at login. macOS holds the real state, so it is read from there and never saved by the app.
@MainActor
final class LoginItem: ObservableObject {
    @Published private(set) var status = SMAppService.mainApp.status
    @Published private(set) var errorMessage: String?

    /// True when registered, even if the user still has to approve it in System Settings.
    var isOn: Bool { status == .enabled || status == .requiresApproval }

    func refresh() {
        status = SMAppService.mainApp.status
    }

    func set(_ enabled: Bool) {
        errorMessage = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        refresh()
        // Registering can throw while approval is pending. The approval hint covers that case.
        if status == .requiresApproval { errorMessage = nil }
    }

    func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
