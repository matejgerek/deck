import Foundation

struct TranscriptFileSpeaker: Codable, Hashable, Sendable {
    var label: String
    var name: String
    var isMe: Bool
}
