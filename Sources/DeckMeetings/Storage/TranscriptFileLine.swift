import Foundation

struct TranscriptFileLine: Codable, Hashable, Sendable {
    var speaker: String
    var start: Double
    var end: Double
    var text: String
    var words: [TranscriptFileWord]
}
