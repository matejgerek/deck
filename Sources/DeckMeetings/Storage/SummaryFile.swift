import Foundation

struct SummaryFile: Codable, Hashable, Sendable {
    var points: [String]
    var suggestions: [SummaryFileSuggestion]
    var extractor: String
    var created: Date
}
