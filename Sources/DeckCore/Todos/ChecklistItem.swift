import Foundation

public struct ChecklistItem: Hashable, Sendable, Codable {
    public var title: String
    public var isDone: Bool

    public init(title: String, isDone: Bool = false) {
        self.title = title
        self.isDone = isDone
    }
}
