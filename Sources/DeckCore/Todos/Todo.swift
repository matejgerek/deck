import Foundation

public struct Todo: Identifiable, Hashable, Sendable, Codable {
    public let id: TodoID
    public var title: String
    public var notes: String
    public var kind: TodoKind
    public var status: TodoStatus
    public var isEvening: Bool
    public var project: String?
    public var projectID: ProjectID?
    public var area: String?
    public var areaID: AreaID?
    public var tags: [String]
    public var deadline: Day?
    public var reminder: Date?
    public var checklist: ChecklistProgress?
    public var checklistItems: [ChecklistItem]
    public var heading: String?
    public var headingID: HeadingID?
    public var when: TodoSchedule?
    public var scheduledDay: Day?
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
        projectID: ProjectID? = nil,
        area: String? = nil,
        areaID: AreaID? = nil,
        tags: [String] = [],
        deadline: Day? = nil,
        reminder: Date? = nil,
        checklist: ChecklistProgress? = nil,
        checklistItems: [ChecklistItem] = [],
        heading: String? = nil,
        headingID: HeadingID? = nil,
        when: TodoSchedule? = nil,
        scheduledDay: Day? = nil,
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
        self.projectID = projectID
        self.area = area
        self.areaID = areaID
        self.tags = tags
        self.deadline = deadline
        self.reminder = reminder
        self.checklist = checklist
        self.checklistItems = checklistItems
        self.heading = heading
        self.headingID = headingID
        self.when = when
        self.scheduledDay = scheduledDay
        self.repeats = repeats
        self.created = created
        self.modified = modified
    }

    public var isInToday: Bool {
        switch when {
        case .today, .evening: true
        default: false
        }
    }

    public var place: TodoPlace {
        if let projectID { return .project(projectID, heading: headingID) }
        if let areaID { return .area(areaID) }
        return .noProjectOrArea
    }
}
