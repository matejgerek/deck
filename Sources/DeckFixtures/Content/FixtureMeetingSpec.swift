import Foundation

struct FixtureMeetingSpec: Sendable {
    var id: String
    var title: String
    var daysFromToday: Int
    var hour: Int
    var minutes: Int
    var event: String?
    var people: [String]
    var languages: [String]
    var summary: [String]
    var suggestions: [FixtureSuggestionSpec]
    var transcript: [(String, String, String)]
}
