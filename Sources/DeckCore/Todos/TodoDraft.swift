import Foundation

public struct TodoDraft: Hashable, Sendable, Codable {
    public var title: String
    public var notes: String
    public var when: TodoSchedule
    public var tags: [String]
    public var deadline: Day?

    public init(title: String, notes: String = "", when: TodoSchedule = .today, tags: [String] = [], deadline: Day? = nil) {
        self.title = title
        self.notes = notes
        self.when = when
        self.tags = tags
        self.deadline = deadline
    }
}
