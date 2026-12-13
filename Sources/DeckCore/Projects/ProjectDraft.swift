import Foundation

public struct ProjectDraft: Hashable, Sendable, Codable {
    public var title: String
    public var notes: String
    public var area: AreaID?
    public var when: TodoSchedule?
    public var deadline: Day?
    public var headings: [String]

    public init(
        title: String,
        notes: String = "",
        area: AreaID? = nil,
        when: TodoSchedule? = nil,
        deadline: Day? = nil,
        headings: [String] = []
    ) {
        self.title = title
        self.notes = notes
        self.area = area
        self.when = when
        self.deadline = deadline
        self.headings = headings
    }
}
