import Foundation

public enum Owner: Hashable, Sendable, Codable {
    case me
    case other(String)
}
