import DeckCore
import Foundation

struct RunWorkspace {
    let directory: URL
    let configFile: URL
    let systemPromptFile: URL

    init(access: AgentAccess, systemPrompt: String) throws(AgentRunError) {
        let manager = FileManager.default
        directory = manager.temporaryDirectory.appendingPathComponent("deck-agent-\(UUID().uuidString)", isDirectory: true)
        configFile = directory.appendingPathComponent("mcp.json")
        systemPromptFile = directory.appendingPathComponent("system.txt")
        let server: [String: Any] = [
            "type": "http",
            "url": access.url.absoluteString,
            "headers": ["Authorization": "Bearer \(access.token)"],
            "alwaysLoad": true,
        ]
        do {
            try manager.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            let data = try JSONSerialization.data(withJSONObject: ["mcpServers": ["deck": server]])
            let owned: [FileAttributeKey: Any] = [.posixPermissions: 0o600]
            guard manager.createFile(atPath: configFile.path, contents: data, attributes: owned),
                  manager.createFile(atPath: systemPromptFile.path, contents: Data(systemPrompt.utf8), attributes: owned) else {
                throw AgentRunError.endpointUnavailable
            }
        } catch {
            try? manager.removeItem(at: directory)
            AgentIOLog.logger.error("Could not write the run workspace: \(error.localizedDescription, privacy: .public)")
            throw .endpointUnavailable
        }
    }

    func remove() {
        try? FileManager.default.removeItem(at: directory)
    }
}
