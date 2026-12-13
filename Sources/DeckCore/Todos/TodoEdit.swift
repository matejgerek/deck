import Foundation

public struct TodoEdit: Hashable, Sendable, Codable {
    public var title: String?
    public var notes: String?
    public var appendNotes: String?
    public var tags: [String]?
    public var deadline: DeadlineChange?
    public var appendChecklist: [String]?

    public init(
        title: String? = nil,
        notes: String? = nil,
        appendNotes: String? = nil,
        tags: [String]? = nil,
        deadline: DeadlineChange? = nil,
        appendChecklist: [String]? = nil
    ) {
        self.title = title
        self.notes = notes
        self.appendNotes = appendNotes
        self.tags = tags
        self.deadline = deadline
        self.appendChecklist = appendChecklist
    }
}
