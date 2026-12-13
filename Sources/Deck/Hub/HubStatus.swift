import AppKit
import DeckState
import Foundation

@MainActor
final class HubStatus {
    private static let request = Notification.Name("com.matejgerek.hub.status.request")
    private static let activationGap: Duration = .seconds(60)
    private var observers: [any NSObjectProtocol] = []
    private var lastReport: ContinuousClock.Instant?

    func start() {
        observers.append(DistributedNotificationCenter.default().addObserver(forName: Self.request, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { self.report() }
        })
        observers.append(NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { _ in
            MainActor.assumeIsolated { self.reportAfterActivation() }
        })
        report()
    }

    // Summoning the overlay activates Deck every time; Hub asks for a fresh report itself when it needs one.
    private func reportAfterActivation() {
        if let lastReport, ContinuousClock.now - lastReport < Self.activationGap { return }
        report()
    }

    func report() {
        guard let folder = Self.statusFolder, let id = Bundle.main.bundleIdentifier else { return }
        lastReport = .now
        Task {
            Self.write(await PermissionReader.current(), id: id, to: folder)
        }
    }

    private static var statusFolder: URL? {
        guard let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        let folder = support.appending(path: "Hub/status", directoryHint: .isDirectory)
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: folder.path, isDirectory: &isFolder), isFolder.boolValue else { return nil }
        return folder
    }

    private static func write(_ permissions: [Permission], id: String, to folder: URL) {
        let status: [String: Any] = [
            "schema": "hub-status/1",
            "id": id,
            "reported": ISO8601DateFormatter().string(from: Date()),
            "permissions": Dictionary(uniqueKeysWithValues: permissions.map { ($0.kind.rawValue, $0.state.rawValue) }),
        ]
        do {
            let data = try JSONSerialization.data(withJSONObject: status, options: [.sortedKeys])
            try data.write(to: folder.appending(path: "\(id).json"), options: .atomic)
            AppLog.app.notice("Hub status reported")
        } catch {
            AppLog.app.error("Couldn't write the Hub status report")
        }
    }
}
