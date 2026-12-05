import Foundation

public struct Speaker: Hashable, Sendable, Codable {
    public var name: String
    public var isMe: Bool

    public init(name: String, isMe: Bool = false) {
        self.name = name
        self.isMe = isMe
    }
}
