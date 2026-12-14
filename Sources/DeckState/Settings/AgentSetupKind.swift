import Foundation

public enum AgentSetupKind: String, CaseIterable, Identifiable, Sendable {
    case claudeCode = "claude_code"
    case codex
    case json

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .claudeCode: "Claude Code"
        case .codex: "Codex"
        case .json: "Cursor, Claude Desktop and others"
        }
    }

    public var hint: String {
        switch self {
        case .claudeCode, .codex: "Run this once in Terminal"
        case .json: "Add this to the app's MCP settings, such as ~/.cursor/mcp.json"
        }
    }
}
