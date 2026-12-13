import DeckCore
import Foundation

extension FixtureTodoProvider: TodoLibrary {
    public func places() async throws -> Places {
        try check()
        let open = projects.filter { $0.status == .open }.map { project in
            var project = project
            project.openTodos = openTodos(in: project.id)
            return project
        }
        let areaIDs = Set(areas.map(\.id))
        return Places(
            areas: areas.map { area in Area(id: area.id, title: area.title, projects: open.filter { $0.areaID == area.id }) },
            projectsWithoutArea: open.filter { $0.areaID.map(areaIDs.contains) != true }
        )
    }

    public func todos(matching query: TodoQuery) async throws -> [Todo] {
        try check()
        if let ids = query.ids {
            return ids.compactMap { id in todos.first { $0.id == id } }
        }
        return list(query.list, days: query.days).filter { matches($0, query) }
    }

    public func createProject(_ draft: ProjectDraft) async throws -> ProjectID {
        try check()
        if let area = draft.area, !areas.contains(where: { $0.id == area }) { throw FixtureError.notFound }
        created += 1
        let id = ProjectID("fixture-project-\(created)")
        let headings = draft.headings.enumerated().map { index, title in
            Heading(id: HeadingID("fixture-heading-\(created)-\(index + 1)"), title: title)
        }
        projects.append(Project(
            id: id,
            title: draft.title,
            notes: draft.notes,
            areaID: draft.area,
            when: draft.when.map(normalize),
            deadline: draft.deadline,
            headings: headings
        ))
        changed()
        return id
    }

    public func apply(_ mutation: ProjectMutation, to project: ProjectID) async throws {
        try check()
        guard let index = projects.firstIndex(where: { $0.id == project }) else { throw FixtureError.notFound }
        switch mutation {
        case .complete, .cancel:
            let open = openTodos(in: project)
            if open > 0 { throw FixtureError.projectHasOpenTodos(open) }
            projects[index].status = mutation == .complete ? .completed : .canceled
        case .reopen: projects[index].status = .open
        case let .schedule(when): projects[index].when = normalize(when)
        case let .edit(edit): self.edit(index, edit)
        case let .move(area):
            if let area, !areas.contains(where: { $0.id == area }) { throw FixtureError.notFound }
            projects[index].areaID = area
        }
        changed()
    }

    private func edit(_ index: Int, _ edit: ProjectEdit) {
        if let title = edit.title {
            projects[index].title = title
            for todo in todos.indices where todos[todo].projectID == projects[index].id {
                todos[todo].project = title
            }
        }
        if let notes = edit.notes { projects[index].notes = notes }
        switch edit.deadline {
        case let .set(day): projects[index].deadline = day
        case .clear: projects[index].deadline = nil
        case nil: break
        }
    }

    private func openTodos(in project: ProjectID) -> Int {
        todos.filter { $0.projectID == project && $0.status == .open }.count
    }
}
