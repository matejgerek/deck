import Foundation

struct ExtractedTodo: Codable, Hashable, Sendable {
    var title: String
    var ownerIsMe: Bool
    var ownerName: String?
    var due: String?
}
