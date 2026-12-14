import Foundation

struct ClaudeDesktopManifest {
    let executable: String
    let serverName: String
    let displayName: String
    let version: String
    let tools: [(name: String, title: String)]
    let hasIcon: Bool

    func json() throws -> Data {
        var manifest: [String: Any] = [
            "manifest_version": "0.3",
            "name": serverName,
            "display_name": displayName,
            "version": version,
            "description": "Your to-dos from Things, today's calendar and recorded meetings, from Deck on this Mac.",
            "long_description": "Read and change what Deck shows: to-dos, projects, the schedule, meetings with "
                + "transcripts and suggested to-dos. Deck must be installed; it opens in the background when needed. "
                + "Every change is logged in Deck, where you can undo it.",
            "author": ["name": "Deck"],
            "server": [
                "type": "binary",
                "entry_point": ClaudeDesktopBundle.launcherPath,
                "mcp_config": ["command": executable, "args": ["--mcp"], "env": [String: String]()],
            ],
            "tools": tools.map { ["name": $0.name, "description": $0.title] },
            "compatibility": ["platforms": ["darwin"]],
        ]
        if hasIcon { manifest["icon"] = ClaudeDesktopBundle.iconPath }
        return try JSONSerialization.data(withJSONObject: manifest, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
    }

    func launcher() -> String {
        let quoted = "'" + executable.replacingOccurrences(of: "'", with: "'\\''") + "'"
        return "#!/bin/sh\nexec \(quoted) --mcp \"$@\"\n"
    }
}
