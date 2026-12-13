import AppKit
import DeckState

extension AppDelegate {
    static let setupShownKey = "setup.shownOnFirstLaunch"

    static func quitIfAnotherCopyIsRunning() -> Bool {
        guard let id = Bundle.main.bundleIdentifier else { return false }
        let mine = ProcessInfo.processInfo.processIdentifier
        let other = NSRunningApplication.runningApplications(withBundleIdentifier: id)
            .contains { $0.processIdentifier != mine && !$0.isTerminated }
        guard other else { return false }
        AppLog.app.error("Another Deck is already running; quitting this copy")
        NSApp.terminate(nil)
        return true
    }

    static func needsSetupOnFirstLaunch(defaults: UserDefaults = .standard) -> Bool {
        guard !defaults.bool(forKey: setupShownKey) else { return false }
        defaults.set(true, forKey: setupShownKey)
        return PermissionReader.thingsData.state != .granted || PermissionReader.calendars != .granted
    }

    static func reloadTodayIfUnavailable(_ board: Board) {
        if case .unavailable = board.today.state {
            board.today.reload(.open)
        }
    }
}
