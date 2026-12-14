import Foundation

enum OutsideClient {
    static let fallback = "An agent"

    static func name(_ params: JSONValue) -> String {
        let info = params["clientInfo"]
        let raw = (info?["name"]?.string ?? "").trimmed
        let lowered = raw.lowercased()
        if lowered.contains("claude-code") || lowered.contains("claude code") { return "Claude Code" }
        if lowered.contains("claude") { return "Claude Desktop" }
        if lowered.contains("codex") { return "Codex" }
        if lowered.contains("cursor") { return "Cursor" }
        let title = (info?["title"]?.string ?? "").trimmed
        let shown = title.isEmpty ? raw : title
        return shown.isEmpty ? fallback : shown.clipped(nameLimit)
    }

    private static let nameLimit = 40
}
