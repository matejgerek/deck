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
    public var checklistItems: [ChecklistItem]
    public var heading: String?
    public var repeats: Bool
    public var created: Date?
    public var modified: Date?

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
        checklist: ChecklistProgress? = nil,
        checklistItems: [ChecklistItem] = [],
        heading: String? = nil,
        repeats: Bool = false,
        created: Date? = nil,
        modified: Date? = nil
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
        self.checklistItems = checklistItems
        self.heading = heading
        self.repeats = repeats
        self.created = created
        self.modified = modified
    }
}
