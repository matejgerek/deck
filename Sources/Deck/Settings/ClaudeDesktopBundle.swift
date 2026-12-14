import AppKit
import DeckAgent
import DeckAgentIO
import Foundation

@MainActor
enum ClaudeDesktopBundle {
    nonisolated static let launcherPath = "server/deck"
    nonisolated static let iconPath = "icon.png"
    private static let claudeBundleID = "com.anthropic.claudefordesktop"
    private nonisolated static let zipLimit: Duration = .seconds(10)
    private static let iconSide: CGFloat = 512

    static func add(executable: String) async -> String? {
        guard let claude = NSWorkspace.shared.urlForApplication(withBundleIdentifier: claudeBundleID) else {
            return "Claude Desktop isn't installed on this Mac"
        }
        let info = Bundle.main.infoDictionary ?? [:]
        let icon = iconPNG()
        let manifest = ClaudeDesktopManifest(
            executable: executable,
            serverName: BuildFlavor.serverName,
            displayName: info["CFBundleDisplayName"] as? String ?? "Deck",
            version: info["CFBundleShortVersionString"] as? String ?? "0.0.0",
            tools: AgentToolCatalog.titles,
            hasIcon: icon != nil
        )
        let target = AgentSocket.url(bundleID: BuildFlavor.bundleID).deletingLastPathComponent()
            .appending(path: "\(manifest.displayName).mcpb")
        do {
            try await Task.detached { try write(manifest, icon: icon, to: target) }.value
        } catch {
            AppLog.app.error("Couldn't make the Claude Desktop extension: \(String(describing: error), privacy: .public)")
            return "Couldn't make the extension for Claude Desktop"
        }
        do {
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = true
            _ = try await NSWorkspace.shared.open([target], withApplicationAt: claude, configuration: configuration)
        } catch {
            AppLog.app.error("Couldn't open Claude Desktop: \(error.localizedDescription, privacy: .public)")
            return "Couldn't open Claude Desktop"
        }
        return nil
    }

    private nonisolated static func write(_ manifest: ClaudeDesktopManifest, icon: Data?, to target: URL) throws {
        let files = FileManager.default
        let staging = files.temporaryDirectory.appending(path: "deck-mcpb-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? files.removeItem(at: staging) }
        let server = staging.appending(path: "server", directoryHint: .isDirectory)
        try files.createDirectory(at: server, withIntermediateDirectories: true)
        try manifest.json().write(to: staging.appending(path: "manifest.json"))
        let launcher = staging.appending(path: launcherPath)
        try Data(manifest.launcher().utf8).write(to: launcher)
        try files.setAttributes([.posixPermissions: 0o755], ofItemAtPath: launcher.path(percentEncoded: false))
        if let icon { try icon.write(to: staging.appending(path: iconPath)) }
        try files.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? files.removeItem(at: target)
        try zip(staging, to: target)
    }

    private nonisolated static func zip(_ folder: URL, to target: URL) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        process.arguments = ["-c", "-k", "--norsrc", folder.path(percentEncoded: false), target.path(percentEncoded: false)]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        let deadline = ContinuousClock.now + zipLimit
        while process.isRunning, ContinuousClock.now < deadline {
            Thread.sleep(forTimeInterval: 0.05)
        }
        if process.isRunning { process.terminate() }
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw CocoaError(.fileWriteUnknown) }
    }

    private static func iconPNG() -> Data? {
        guard let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"), let image = NSImage(contentsOf: url) else {
            return nil
        }
        var rect = NSRect(x: 0, y: 0, width: iconSide, height: iconSide)
        guard let cgImage = image.cgImage(forProposedRect: &rect, context: nil, hints: nil) else { return nil }
        return NSBitmapImageRep(cgImage: cgImage).representation(using: .png, properties: [:])
    }
}
