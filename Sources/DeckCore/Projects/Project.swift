import Foundation

public struct Project: Identifiable, Hashable, Sendable, Codable {
    public let id: ProjectID
    public var title: String
    public var notes: String
    public var status: TodoStatus
    public var areaID: AreaID?
    public var when: TodoSchedule?
    public var deadline: Day?
    public var openTodos: Int
    public var headings: [Heading]

    public init(
        id: ProjectID,
        title: String,
        notes: String = "",
        status: TodoStatus = .open,
        areaID: AreaID? = nil,
        when: TodoSchedule? = nil,
        deadline: Day? = nil,
        openTodos: Int = 0,
        headings: [Heading] = []
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.status = status
        self.areaID = areaID
        self.when = when
        self.deadline = deadline
        self.openTodos = openTodos
        self.headings = headings
    }
}
