import Foundation

public enum ActivitySource: String, Hashable, Sendable, Codable {
    case key
    case click
    case palette
    case voice
    case mcp
    case deeplink
    case auto
}
