import Foundation

public struct TodoDraft: Hashable, Sendable, Codable {
    public var title: String
    public var notes: String
    public var when: TodoSchedule
    public var tags: [String]
    public var deadline: Day?
    public var place: TodoPlace?
    public var checklist: [String]

    public init(
        title: String,
        notes: String = "",
        when: TodoSchedule = .today,
        tags: [String] = [],
        deadline: Day? = nil,
        place: TodoPlace? = nil,
        checklist: [String] = []
    ) {
        self.title = title
        self.notes = notes
        self.when = when
        self.tags = tags
        self.deadline = deadline
        self.place = place
        self.checklist = checklist
    }
}
