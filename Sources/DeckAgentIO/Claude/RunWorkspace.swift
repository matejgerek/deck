import DeckCore
import Foundation

struct RunWorkspace {
    let directory: URL
    let configFile: URL

    init(access: AgentAccess) throws(AgentRunError) {
        let manager = FileManager.default
        directory = manager.temporaryDirectory.appendingPathComponent("deck-agent-\(UUID().uuidString)", isDirectory: true)
        configFile = directory.appendingPathComponent("mcp.json")
        let server: [String: Any] = [
            "type": "http",
            "url": access.url.absoluteString,
            "headers": ["Authorization": "Bearer \(access.token)"],
            "alwaysLoad": true,
        ]
        do {
            try manager.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            let data = try JSONSerialization.data(withJSONObject: ["mcpServers": ["deck": server]])
            guard manager.createFile(atPath: configFile.path, contents: data, attributes: [.posixPermissions: 0o600]) else {
                throw AgentRunError.endpointUnavailable
            }
        } catch {
            try? manager.removeItem(at: directory)
            AgentIOLog.logger.error("Could not write the MCP config: \(error.localizedDescription, privacy: .public)")
            throw .endpointUnavailable
        }
    }

    func remove() {
        try? FileManager.default.removeItem(at: directory)
    }
}
