import DeckCore
import Foundation

extension PlaceIndex {
    func destination(
        project: String?,
        area: String?,
        heading: String?,
        currentProject: ProjectID?,
        ids: AgentIDs
    ) throws(IDProblem) -> (place: TodoPlace, name: String)? {
        if let project, !Self.isNone(project) {
            let found = try self.project(project, ids: ids)
            let chosen = try heading.map { text throws(IDProblem) in try self.heading(text, in: found, ids: ids) }
            return (.project(found.id, heading: chosen?.id), chosen.map { "\(found.title) › \($0.title)" } ?? found.title)
        }
        if let area, !Self.isNone(area) {
            let found = try self.area(area, ids: ids)
            return (.area(found.id), found.title)
        }
        if project != nil || area != nil { return (.noProjectOrArea, "No project or area") }
        guard let heading else { return nil }
        guard let currentProject, let found = places.project(currentProject) else {
            throw IDProblem("A heading belongs to a project; give the project too.")
        }
        let chosen = try self.heading(heading, in: found, ids: ids)
        return (.project(found.id, heading: chosen.id), "\(found.title) › \(chosen.title)")
    }
}
