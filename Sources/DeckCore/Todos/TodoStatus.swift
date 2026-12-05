import Foundation

public enum TodoStatus: String, Hashable, Sendable, Codable {
    case open
    case completed
    case canceled
}
