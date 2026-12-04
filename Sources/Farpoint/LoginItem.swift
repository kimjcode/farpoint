import ServiceManagement

/// "Open at login" through SMAppService: no entitlement, no helper app.
@MainActor
enum LoginItem {
    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    /// A note for the user about the current state, or nil when nothing needs doing.
    static var note: String? {
        SMAppService.mainApp.status == .requiresApproval ? Strings.loginNeedsApproval : nil
    }

    /// Turns the login item on or off. Returns a note for the user if it didn't work.
    static func set(_ enabled: Bool) -> String? {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            return Strings.loginFailed
        }
        return note
    }

    static func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
