import Foundation

@MainActor
public struct AgentSetup {
    public var executable: String?
    public var serverName: String
    public var copy: @MainActor (String) -> Void
    public var addToClaudeDesktop: @MainActor () async -> String?

    public init(
        executable: String?,
        serverName: String,
        copy: @escaping @MainActor (String) -> Void,
        addToClaudeDesktop: @escaping @MainActor () async -> String?
    ) {
        self.executable = executable
        self.serverName = serverName
        self.copy = copy
        self.addToClaudeDesktop = addToClaudeDesktop
    }

    public static let none = AgentSetup(executable: nil, serverName: "deck", copy: { _ in }, addToClaudeDesktop: { nil })

    public func text(for kind: AgentSetupKind) -> String? {
        guard let executable else { return nil }
        switch kind {
        case .claudeCode:
            return "claude mcp add -s user \(serverName) -- \(Self.shellQuoted(executable)) --mcp"
        case .codex:
            return "codex mcp add \(serverName) -- \(Self.shellQuoted(executable)) --mcp"
        case .json:
            let entry = "{\"command\":\(Self.jsonQuoted(executable)),\"args\":[\"--mcp\"]}"
            return "{\"mcpServers\":{\(Self.jsonQuoted(serverName)):\(entry)}}"
        }
    }

    private static func shellQuoted(_ text: String) -> String {
        var escaped = ""
        for character in text {
            if "\"\\$`".contains(character) { escaped.append("\\") }
            escaped.append(character)
        }
        return "\"\(escaped)\""
    }

    private static func jsonQuoted(_ text: String) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        guard let data = try? encoder.encode(text), let quoted = String(data: data, encoding: .utf8) else { return "\"\"" }
        return quoted
    }
}
