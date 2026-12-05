import Foundation

struct RecordingJournalSegment: Decodable, Hashable, Sendable {
    var index: Int
    var file: String
}
