import Foundation

public struct AgentAccess: Hashable, Sendable, CustomStringConvertible {
    public var url: URL
    public var token: String

    public init(url: URL, token: String) {
        self.url = url
        self.token = token
    }

    public var description: String { "AgentAccess(\(url.absoluteString), token redacted)" }
}
