import Foundation

struct SocketHandlers: Sendable {
    let handle: AgentSocketServer.Handler
    let closed: AgentSocketServer.Closed
}
