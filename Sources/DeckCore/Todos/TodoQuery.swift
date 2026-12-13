import Foundation

public struct TodoQuery: Hashable, Sendable, Codable {
    public var list: TodoList?
    public var project: ProjectID?
    public var area: AreaID?
    public var tag: String?
    public var search: String?
    public var ids: [TodoID]?
    public var days: Int

    public init(
        list: TodoList? = nil,
        project: ProjectID? = nil,
        area: AreaID? = nil,
        tag: String? = nil,
        search: String? = nil,
        ids: [TodoID]? = nil,
        days: Int = 7
    ) {
        self.list = list
        self.project = project
        self.area = area
        self.tag = tag
        self.search = search
        self.ids = ids
        self.days = days
    }

    public static let today = TodoQuery(list: .today)
}
