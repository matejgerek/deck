import Foundation

public struct ProjectEdit: Hashable, Sendable, Codable {
    public var title: String?
    public var notes: String?
    public var deadline: DeadlineChange?

    public init(title: String? = nil, notes: String? = nil, deadline: DeadlineChange? = nil) {
        self.title = title
        self.notes = notes
        self.deadline = deadline
    }
}
