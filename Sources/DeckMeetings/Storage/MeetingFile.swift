import DeckCore
import Foundation

struct MeetingFile: Codable, Hashable, Sendable {
    var id: MeetingID
    var title: String
    var start: Date
    var event: EventID?
    var people: [String]
    var languages: [String]
    var durationSeconds: Double?
    var audioFolder: String?
    var recording: Bool
    var created: Date
}
