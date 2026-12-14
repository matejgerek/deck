import DeckCore
import Foundation

public actor FixtureTodoProvider: TodoProvider {
    let day: Day
    let calendar: Calendar
    private let failure: FixtureFailure
    private let broadcaster = Broadcaster<Void>()
    var todos: [Todo]
    var areas: [Area]
    var projects: [Project]
    var inbox: Set<TodoID>
    var logged: Set<TodoID>
    var created = 0

    init(content: FixtureTodoContent, day: Day, calendar: Calendar, failure: FixtureFailure) {
        self.day = day
        self.calendar = calendar
        self.failure = failure
        todos = content.todos
        areas = content.areas
        projects = content.projects
        inbox = content.inbox
        logged = content.logged
    }

    public nonisolated var changes: AsyncStream<Void> { broadcaster.stream() }

    public var health: Health {
        switch failure {
        case .none: .ok
        case .unavailable:
            .unavailable(
                reason: "Things 3 hasn't been opened on this Mac yet",
                fix: HealthFix(title: "Open Things", url: URL(string: "things:///"))
            )
        case .failing: .degraded(reason: "Simulated failure")
        }
    }

    public func today() async throws -> TodaySnapshot {
        try check()
        return TodaySnapshot(day: day, todos: todos.filter(isInToday))
    }

    public func openWork() async throws -> TodaySnapshot {
        try check()
        let inToday = todos.filter(isInToday)
        let seen = Set(inToday.map(\.id))
        return TodaySnapshot(day: day, todos: inToday + list(.anytime, days: 0).filter { !seen.contains($0.id) })
    }

    @discardableResult
    public func apply(_ mutation: TodoMutation, to todo: TodoID) async throws -> TodoWriteReport {
        try check()
        guard let index = todos.firstIndex(where: { $0.id == todo }) else { throw FixtureError.notFound }
        switch mutation {
        case .complete: todos[index].status = .completed
        case .reopen: todos[index].status = .open
        case .cancel: todos[index].status = .canceled
        case .trash:
            todos.remove(at: index)
            inbox.remove(todo)
        case let .schedule(when, _): schedule(index, when)
        case let .edit(edit): self.edit(index, edit)
        case let .move(place): try move(index, to: place)
        }
        changed()
        return TodoWriteReport(path: .url, attempts: 1, confirmTime: .milliseconds(240))
    }

    public func create(_ draft: TodoDraft) async throws -> TodoID {
        try check()
        created += 1
        let id = TodoID("fixture-\(created)")
        todos.append(Todo(id: id, title: draft.title, notes: draft.notes, tags: draft.tags, deadline: draft.deadline))
        let index = todos.count - 1
        schedule(index, draft.when)
        if let place = draft.place {
            do {
                try move(index, to: place)
            } catch {
                todos.remove(at: index)
                throw error
            }
        }
        if !draft.checklist.isEmpty { edit(index, TodoEdit(appendChecklist: draft.checklist)) }
        changed()
        return id
    }

    private func schedule(_ index: Int, _ when: TodoSchedule) {
        let normalized = normalize(when)
        todos[index].when = normalized == .anytime ? nil : normalized
        todos[index].isEvening = normalized == .evening
        inbox.remove(todos[index].id)
    }

    private func edit(_ index: Int, _ edit: TodoEdit) {
        if let title = edit.title { todos[index].title = title }
        if let notes = edit.notes { todos[index].notes = notes }
        if let more = edit.appendNotes {
            let notes = todos[index].notes
            todos[index].notes = notes.isEmpty ? more : notes + "\n" + more
        }
        if let tags = edit.tags { todos[index].tags = tags }
        if let items = edit.appendChecklist {
            todos[index].checklistItems += items.map { ChecklistItem(title: $0) }
            let total = todos[index].checklistItems.count
            let done = todos[index].checklistItems.filter(\.isDone).count
            todos[index].checklist = ChecklistProgress(done: done, total: total)
        }
        switch edit.deadline {
        case let .set(day): todos[index].deadline = day
        case .clear: todos[index].deadline = nil
        case nil: break
        }
    }

    private func move(_ index: Int, to place: TodoPlace) throws {
        var todo = todos[index]
        todo.projectID = nil
        todo.project = nil
        todo.headingID = nil
        todo.heading = nil
        todo.areaID = nil
        todo.area = nil
        switch place {
        case .noProjectOrArea: break
        case let .area(area):
            guard let found = areas.first(where: { $0.id == area }) else { throw FixtureError.notFound }
            todo.areaID = area
            todo.area = found.title
        case let .project(project, heading):
            guard let found = projects.first(where: { $0.id == project }) else { throw FixtureError.notFound }
            todo.projectID = project
            todo.project = found.title
            if let heading {
                guard let title = found.headings.first(where: { $0.id == heading })?.title else { throw FixtureError.notFound }
                todo.headingID = heading
                todo.heading = title
            }
        }
        todos[index] = todo
        if place != .noProjectOrArea { inbox.remove(todo.id) }
    }

    func changed() {
        broadcaster.send(())
    }

    func check() throws {
        switch failure {
        case .none: return
        case .unavailable: throw FixtureError.unavailable
        case .failing: throw FixtureError.simulatedFailure
        }
    }
}
