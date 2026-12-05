import AppKit
import Foundation

enum ThingsURLOpener {
    static let bundleID = "com.culturedcode.ThingsMac"

    static var isThingsRunning: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).isEmpty
    }

    static var isThingsActive: Bool {
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).contains { $0.isActive }
    }

    static func open(_ url: URL) async throws {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = false
        configuration.addsToRecentItems = false
        configuration.promptsUserIfNeeded = false
        do {
            _ = try await NSWorkspace.shared.open(url, configuration: configuration)
        } catch {
            throw ThingsError.urlNotOpened
        }
    }
}
