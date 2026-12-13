import DeckCore
import Foundation

extension ThingsTodoProvider {
    public func createProject(_ draft: ProjectDraft) async throws -> ProjectID {
        let id = try await createSerially(title: draft.title, isProject: true, command: .addProject(draft))
        if !draft.headings.isEmpty {
            let clock = ContinuousClock()
            let deadline = clock.now + confirmationWindow()
            while try await headingIDs(ofProject: id).count < draft.headings.count, clock.now < deadline {
                try await Task.sleep(for: .milliseconds(100))
            }
            let found = try await headingIDs(ofProject: id).count
            if found < draft.headings.count {
                log.error("Things created the project with \(found, privacy: .public) of \(draft.headings.count) headings")
            }
        }
        return ProjectID(id)
    }

    public func apply(_ mutation: ProjectMutation, to project: ProjectID) async throws {
        let id = project.rawValue
        guard let state = try await state(of: id), state.isProject, !state.trashed else {
            throw ThingsError.projectNotFound(id)
        }
        // Things completes or cancels every open to-do of the project along with it, without asking.
        if mutation == .complete || mutation == .cancel {
            let open = try await openTodoCount(inProject: id)
            if open > 0 { throw ThingsError.projectHasOpenTodos(open) }
        }
        _ = try await write(Self.todoMutation(for: mutation), to: state)
    }

    private static func todoMutation(for mutation: ProjectMutation) -> TodoMutation {
        switch mutation {
        case .complete: .complete
        case .cancel: .cancel
        case .reopen: .reopen
        case let .schedule(when): .schedule(when)
        case let .edit(edit): .edit(TodoEdit(title: edit.title, notes: edit.notes, deadline: edit.deadline))
        case let .move(area): .move(area.map(TodoPlace.area) ?? .noProjectOrArea)
        }
    }
}
