import Foundation

struct ExtractionInput: Hashable, Sendable {
    var title: String
    var date: Date
    var people: [String]
    var userName: String?
    var transcript: TranscriptFile
}
