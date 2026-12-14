import Foundation

public enum AgentSocket {
    public static func url(bundleID: String) -> URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appending(path: "Library/Application Support")
        return support.appending(path: bundleID, directoryHint: .isDirectory).appending(path: "mcp.sock")
    }
}
