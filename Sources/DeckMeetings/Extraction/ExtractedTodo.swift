import Foundation

struct ExtractedTodo: Codable, Hashable, Sendable {
    var title: String
    var due: String?
}
