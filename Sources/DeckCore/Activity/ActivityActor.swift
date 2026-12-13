import Foundation

public enum ActivityActor: String, Hashable, Sendable, Codable {
    case user
    case agent
    case system
}
