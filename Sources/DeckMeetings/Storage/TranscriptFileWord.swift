import Foundation

struct TranscriptFileWord: Codable, Hashable, Sendable {
    var text: String
    var start: Double
    var end: Double
}
