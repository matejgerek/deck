import Foundation

struct Extraction: Codable, Hashable, Sendable {
    var summary: [String]
    var suggestedTodos: [ExtractedTodo]
    var speakers: [ExtractedSpeaker]
    var languages: [String]
}
