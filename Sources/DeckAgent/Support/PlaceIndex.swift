import DeckCore
import Foundation

@MainActor
struct PlaceIndex {
    let places: Places

    func register(in ids: AgentIDs) {
        for area in places.areas { _ = ids.area(area.id) }
        for project in places.projects {
            _ = ids.project(project.id)
            for heading in project.headings { _ = ids.heading(heading.id) }
        }
    }

    func project(_ text: String, ids: AgentIDs) throws(IDProblem) -> Project {
        if let found = places.projects.first(where: { matches(text, kind: .project, raw: $0.id.rawValue, title: $0.title, ids: ids) }) {
            return found
        }
        throw IDProblem("No open project \(text.quoted()). Use a project id or exact title from get_projects.")
    }

    func area(_ text: String, ids: AgentIDs) throws(IDProblem) -> Area {
        if let found = places.areas.first(where: { matches(text, kind: .area, raw: $0.id.rawValue, title: $0.title, ids: ids) }) {
            return found
        }
        throw IDProblem("No area \(text.quoted()). Use an area id or exact title from get_projects.")
    }

    func heading(_ text: String, in project: Project, ids: AgentIDs) throws(IDProblem) -> Heading {
        if let found = project.headings.first(where: { matches(text, kind: .heading, raw: $0.id.rawValue, title: $0.title, ids: ids) }) {
            return found
        }
        let known = project.headings.map(\.title).joined(separator: ", ")
        let hint = known.isEmpty ? "it has no headings, and Things can't add headings later" : "its headings are \(known)"
        throw IDProblem("The project \(project.title) has no heading \(text.quoted()); \(hint).")
    }

    func areaTitle(_ id: AreaID?) -> String? {
        id.flatMap { places.area($0)?.title }
    }

    func name(of place: TodoPlace) -> String {
        switch place {
        case .noProjectOrArea: return "No project or area"
        case let .area(id): return places.area(id)?.title ?? "an area"
        case let .project(id, heading):
            guard let project = places.project(id) else { return "a project" }
            let headingTitle = heading.flatMap { id in project.headings.first { $0.id == id }?.title }
            return headingTitle.map { "\(project.title) › \($0)" } ?? project.title
        }
    }

    private func matches(_ text: String, kind: AgentIDKind, raw: String, title: String, ids: AgentIDs) -> Bool {
        if let parsed = IDText(text), parsed.kind == nil || parsed.kind == kind, parsed.code == ids.code(kind, raw) { return true }
        return title.compare(text.trimmed, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
    }

    static func isNone(_ text: String) -> Bool {
        ["none", "no project", "no area", "no project or area", ""].contains(text.trimmed.lowercased())
    }
}
