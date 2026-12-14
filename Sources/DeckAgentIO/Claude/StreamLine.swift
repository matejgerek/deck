import DeckCore
import Foundation

struct StreamLine: Decodable {
    struct Server: Decodable {
        var name: String
        var status: String
    }

    struct Message: Decodable {
        var content: [StreamBlock]?
    }

    var type: String
    var subtype: String?
    var mcpServers: [Server]?
    var result: String?
    var isError: Bool?
    var totalCostUSD: Double?
    var durationMS: Int?
    var numTurns: Int?
    var message: Message?
    var event: StreamEvent?

    enum CodingKeys: String, CodingKey {
        case type
        case subtype
        case mcpServers = "mcp_servers"
        case result
        case isError = "is_error"
        case totalCostUSD = "total_cost_usd"
        case durationMS = "duration_ms"
        case numTurns = "num_turns"
        case message
        case event
    }

    var isInit: Bool { type == "system" && subtype == "init" }

    var isTurnLimit: Bool { type == "result" && subtype == "error_max_turns" }

    var startsMessage: Bool { type == "stream_event" && event?.type == "message_start" }

    var endsWithToolUse: Bool { type == "stream_event" && event?.delta?.stopReason == "tool_use" }

    var toolUses: [StreamBlock] {
        guard type == "assistant" else { return [] }
        return message?.content?.filter { $0.type == "tool_use" } ?? []
    }

    var toolResults: [StreamBlock] {
        guard type == "user" else { return [] }
        return message?.content?.filter { $0.type == "tool_result" } ?? []
    }

    func serverConnected(_ name: String) -> Bool {
        mcpServers?.contains { $0.name == name && $0.status == "connected" } ?? false
    }

    var reply: AgentReply? {
        guard type == "result" else { return nil }
        return AgentReply(
            text: result ?? "",
            isError: isError ?? false,
            costUSD: totalCostUSD,
            duration: .milliseconds(durationMS ?? 0),
            turns: numTurns ?? 0
        )
    }
}
