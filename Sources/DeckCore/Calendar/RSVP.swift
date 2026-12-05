import Foundation

public enum RSVP: String, Hashable, Sendable, Codable {
    case unknown
    case pending
    case accepted
    case tentative
    case declined
}
