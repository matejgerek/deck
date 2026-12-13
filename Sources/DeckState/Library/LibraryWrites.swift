import DeckCore
import Foundation

@MainActor
public final class LibraryWrites {
    let today: TodayStore
    let library: any TodoLibrary
    let timeout: Duration

    public init(today: TodayStore, library: any TodoLibrary, timeout: Duration = .seconds(30)) {
        self.today = today
        self.library = library
        self.timeout = timeout
    }

    var actions: ActionCenter { today.actions }
    var activity: ActivityTracker { today.activity }

    @discardableResult
    public func apply(_ mutation: TodoMutation, to todo: Todo, placeTitle: String? = nil) async -> IntentOutcome {
        if let refusal = refusal(for: mutation, on: todo) { return .refused(refusal) }
        let text = LibraryText.done(mutation, placeTitle: placeTitle)
        let event = LibraryText.event(mutation)
        let provider = today.provider
        let id = todo.id
        let started = activity.now()
        let corr = activity.correlation()
        let error = await attempt { try await provider.apply(mutation, to: id) }
        activity.log(
            event, target: .todo(id), outcome: error.map(ActivityError.outcome) ?? .ok, ms: activity.milliseconds(since: started),
            corr: corr, label: todo.title, p: LibraryText.properties(mutation, error: error)
        )
        if let error {
            StateLog.state.error("A to-do change outside Today failed: \(String(describing: error), privacy: .public)")
            return .refused(Self.refusal(error, title: todo.title))
        }
        var undo: (@MainActor () -> Void)?
        if let inverse = LibraryInverse.todo(mutation, original: todo) {
            undo = { [weak self] in self?.revert(inverse, on: todo) }
        }
        actions.done(text, event: event, corr: corr, undo: undo)
        today.reload(.change)
        return .ok("\(text): \(todo.title)")
    }

    public func createProject(_ draft: ProjectDraft) async -> (id: ProjectID?, outcome: IntentOutcome) {
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return (nil, .refused("A project needs a title")) }
        var draft = draft
        draft.title = title
        let library = library
        let started = activity.now()
        let corr = activity.correlation()
        let result: Result<ProjectID, any Error>
        do {
            result = .success(try await Deadline.run(within: timeout) { [draft] in try await library.createProject(draft) })
        } catch {
            result = .failure(error)
        }
        var properties: [String: ActivityValue] = ["kind": "project", "via": "mcp", "heading_count": .int(draft.headings.count)]
        if let area = draft.area { properties["area_id"] = .string(area.rawValue) }
        switch result {
        case let .success(id):
            activity.log("todo.created", target: .project(id), outcome: .ok, ms: activity.milliseconds(since: started),
                         corr: corr, label: title, p: properties)
            actions.done("Added project", event: "todo.created", corr: corr, undo: nil)
            return (id, .ok("Added project: \(title)"))
        case let .failure(error):
            properties["error"] = .string(ActivityError.code(error))
            activity.log("todo.created", target: nil, outcome: ActivityError.outcome(error), ms: activity.milliseconds(since: started),
                         corr: corr, label: title, p: properties)
            guard !(error is TimeoutError) else { return (nil, .refused(Self.refusal(error, title: title))) }
            return (nil, .refused("Things didn't add the project (\(ActivityError.code(error))): \(title)"))
        }
    }

    @discardableResult
    public func apply(_ mutation: ProjectMutation, to project: Project, areaTitle: String? = nil) async -> IntentOutcome {
        if let refusal = await refusal(for: mutation, on: project) { return .refused(refusal) }
        let text = LibraryText.done(mutation, areaTitle: areaTitle)
        let event = LibraryText.event(mutation)
        let library = library
        let id = project.id
        let started = activity.now()
        let corr = activity.correlation()
        let error = await attempt { try await library.apply(mutation, to: id) }
        var properties = LibraryText.properties(mutation)
        if let error { properties["error"] = .string(ActivityError.code(error)) }
        activity.log(
            event, target: .project(id), outcome: error.map(ActivityError.outcome) ?? .ok, ms: activity.milliseconds(since: started),
            corr: corr, label: project.title, p: properties
        )
        if let error {
            StateLog.state.error("A project change failed: \(String(describing: error), privacy: .public)")
            return .refused(Self.refusal(error, title: project.title))
        }
        var undo: (@MainActor () -> Void)?
        if let inverse = LibraryInverse.project(mutation, original: project) {
            undo = { [weak self] in self?.revert(inverse, on: project) }
        }
        actions.done(text, event: event, corr: corr, undo: undo)
        today.reload(.change)
        return .ok("\(text): \(project.title)")
    }

    private static func refusal(_ error: any Error, title: String) -> String {
        guard error is TimeoutError else {
            return "Things didn't take the change (\(ActivityError.code(error))); try again later: \(title)"
        }
        return "Things hasn't confirmed it yet and it may still land; check before retrying: \(title)"
    }

    private func attempt<Value: Sendable>(_ write: @escaping @Sendable () async throws -> Value) async -> (any Error)? {
        do {
            _ = try await Deadline.run(within: timeout, write)
            return nil
        } catch {
            return error
        }
    }

    private func refusal(for mutation: TodoMutation, on todo: Todo) -> String? {
        switch mutation {
        case .trash: "Deck doesn't trash to-dos; the user can do that in Things"
        case .complete where todo.status != .open: "It's already done: \(todo.title)"
        case .cancel where todo.status != .open: "It's already closed; reopen it first: \(todo.title)"
        case .reopen where todo.status == .open: "It's still open: \(todo.title)"
        case .schedule where todo.status != .open: "It's already done; reopen it first: \(todo.title)"
        case let .edit(edit) where edit.isEmpty: "Nothing to change: \(todo.title)"
        case let .move(place) where place == todo.place: "It's already there: \(todo.title)"
        default: nil
        }
    }

    private func refusal(for mutation: ProjectMutation, on project: Project) async -> String? {
        switch mutation {
        case .complete, .cancel:
            guard project.status == .open else { return "It's already closed: \(project.title)" }
            let library = library
            let id = project.id
            let open = (try? await Deadline.run(within: timeout) { try await library.todos(matching: TodoQuery(project: id)) }) ?? []
            let titles = open.filter { $0.status == .open }.map(\.title)
            guard !titles.isEmpty else { return nil }
            return "\(project.title) still has \(titles.count) open to-dos (\(titles.prefix(8).joined(separator: "; "))); "
                + "complete or move them first"
        case .reopen where project.status == .open:
            return "It's still open: \(project.title)"
        case let .edit(edit) where edit.title == nil && edit.notes == nil && edit.deadline == nil:
            return "Nothing to change: \(project.title)"
        case let .move(area) where area == project.areaID:
            return "It's already there: \(project.title)"
        default:
            return nil
        }
    }

    private func revert(_ mutation: TodoMutation, on todo: Todo) {
        let provider = today.provider
        let id = todo.id
        Task { [weak self] in
            guard let self else { return }
            if let error = await self.attempt({ try await provider.apply(mutation, to: id) }) {
                StateLog.state.error("Undoing a to-do change failed: \(String(describing: error), privacy: .public)")
                self.actions.failed("Couldn't undo it: \(todo.title)") { [weak self] in self?.revert(mutation, on: todo) }
                return
            }
            self.today.reload(.change)
        }
    }

    private func revert(_ mutation: ProjectMutation, on project: Project) {
        let library = library
        let id = project.id
        Task { [weak self] in
            guard let self else { return }
            if let error = await self.attempt({ try await library.apply(mutation, to: id) }) {
                StateLog.state.error("Undoing a project change failed: \(String(describing: error), privacy: .public)")
                self.actions.failed("Couldn't undo it: \(project.title)") { [weak self] in self?.revert(mutation, on: project) }
            }
        }
    }
}
