import Foundation

public struct Area: Identifiable, Hashable, Sendable, Codable {
    public let id: AreaID
    public var title: String
    public var projects: [Project]

    public init(id: AreaID, title: String, projects: [Project] = []) {
        self.id = id
        self.title = title
        self.projects = projects
    }
}
