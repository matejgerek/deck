import DeckCore
import Foundation

struct StreamLine: Decodable {
    struct Server: Decodable {
        var name: String
        var status: String
    }

    var type: String
    var subtype: String?
    var mcpServers: [Server]?
    var result: String?
    var isError: Bool?
    var totalCostUSD: Double?
    var durationMS: Int?
    var numTurns: Int?

    enum CodingKeys: String, CodingKey {
        case type
        case subtype
        case mcpServers = "mcp_servers"
        case result
        case isError = "is_error"
        case totalCostUSD = "total_cost_usd"
        case durationMS = "duration_ms"
        case numTurns = "num_turns"
    }

    var isInit: Bool { type == "system" && subtype == "init" }

    var isTurnLimit: Bool { type == "result" && subtype == "error_max_turns" }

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
