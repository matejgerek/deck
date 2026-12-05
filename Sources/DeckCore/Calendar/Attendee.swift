import Foundation

public struct Attendee: Hashable, Sendable, Codable {
    public var name: String
    public var email: String?
    public var rsvp: RSVP
    public var isMe: Bool

    public init(name: String, email: String? = nil, rsvp: RSVP = .unknown, isMe: Bool = false) {
        self.name = name
        self.email = email
        self.rsvp = rsvp
        self.isMe = isMe
    }
}
