import DeckCore
import Foundation

enum MCPCaller {
    case voice(AgentRunID)
    case outside(connection: Int)

    var key: String {
        switch self {
        case let .voice(run): "voice:" + run.rawValue
        case let .outside(connection): "outside:\(connection)"
        }
    }
}
