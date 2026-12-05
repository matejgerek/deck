import DeckState
import Foundation
import ServiceManagement

struct LoginItem: LoginItemControl {
    private static let defaultAppliedKey = "loginItemDefaultApplied"

    var state: LoginItemState {
        guard !BuildFlavor.isDevelopment else { return .developmentBuild }
        switch SMAppService.mainApp.status {
        case .enabled: return .enabled
        case .requiresApproval: return .needsApproval
        default: return .disabled
        }
    }

    func setEnabled(_ enabled: Bool) throws {
        guard !BuildFlavor.isDevelopment else { return }
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }

    func applyDefaultOnce() {
        let defaults = UserDefaults.standard
        guard !BuildFlavor.isDevelopment, !defaults.bool(forKey: Self.defaultAppliedKey) else { return }
        defaults.set(true, forKey: Self.defaultAppliedKey)
        do {
            try SMAppService.mainApp.register()
        } catch {
            AppLog.app.error("Open at login couldn't be turned on: \(error.localizedDescription, privacy: .public)")
        }
    }
}
