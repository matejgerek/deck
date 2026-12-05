import Foundation

public struct Todo: Identifiable, Hashable, Sendable, Codable {
    public let id: TodoID
    public var title: String
    public var notes: String
    public var kind: TodoKind
    public var status: TodoStatus
    public var isEvening: Bool
    public var project: String?
    public var area: String?
    public var tags: [String]
    public var deadline: Day?
    public var reminder: Date?
    public var checklist: ChecklistProgress?

    public init(
        id: TodoID,
        title: String,
        notes: String = "",
        kind: TodoKind = .todo,
        status: TodoStatus = .open,
        isEvening: Bool = false,
        project: String? = nil,
        area: String? = nil,
        tags: [String] = [],
        deadline: Day? = nil,
        reminder: Date? = nil,
        checklist: ChecklistProgress? = nil
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.kind = kind
        self.status = status
        self.isEvening = isEvening
        self.project = project
        self.area = area
        self.tags = tags
        self.deadline = deadline
        self.reminder = reminder
        self.checklist = checklist
    }
}
