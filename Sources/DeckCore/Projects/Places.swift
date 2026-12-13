import Foundation

public struct Places: Hashable, Sendable, Codable {
    public var areas: [Area]
    public var projectsWithoutArea: [Project]

    public init(areas: [Area] = [], projectsWithoutArea: [Project] = []) {
        self.areas = areas
        self.projectsWithoutArea = projectsWithoutArea
    }

    public var projects: [Project] { areas.flatMap(\.projects) + projectsWithoutArea }

    public func area(_ id: AreaID) -> Area? {
        areas.first { $0.id == id }
    }

    public func project(_ id: ProjectID) -> Project? {
        projects.first { $0.id == id }
    }

    public func heading(_ id: HeadingID) -> (project: Project, heading: Heading)? {
        for project in projects {
            if let heading = project.headings.first(where: { $0.id == id }) { return (project, heading) }
        }
        return nil
    }
}
