import Foundation

public enum AgentRunError: Error, Hashable, Sendable {
    case claudeNotFound
    case endpointUnavailable
    case serverNotConnected
    case timedOut
    case cancelled
    case failed(code: Int32)
    case invalidOutput
}
