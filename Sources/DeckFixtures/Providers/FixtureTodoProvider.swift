import DeckCore
import Foundation

public actor FixtureTodoProvider: TodoProvider {
    private let failure: FixtureFailure
    private let broadcaster = Broadcaster<Void>()
    private var snapshot: TodaySnapshot
    private var created = 0

    init(snapshot: TodaySnapshot, failure: FixtureFailure) {
        self.snapshot = snapshot
        self.failure = failure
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
        return snapshot
    }

    @discardableResult
    public func apply(_ mutation: TodoMutation, to todo: TodoID) async throws -> TodoWriteReport {
        try check()
        guard let index = snapshot.todos.firstIndex(where: { $0.id == todo }) else { throw FixtureError.notFound }
        switch mutation {
        case .complete: snapshot.todos[index].status = .completed
        case .reopen: snapshot.todos[index].status = .open
        case .cancel: snapshot.todos[index].status = .canceled
        case .trash: snapshot.todos.remove(at: index)
        case let .schedule(when, _): schedule(index, when)
        case let .edit(edit): self.edit(index, edit)
        case let .move(place): move(index, to: place)
        }
        broadcaster.send(())
        return TodoWriteReport(path: .url, attempts: 1, confirmTime: .milliseconds(240))
    }

    public func create(_ draft: TodoDraft) async throws -> TodoID {
        try check()
        created += 1
        let id = TodoID("fixture-\(created)")
        if draft.when == .today || draft.when == .evening {
            let index = snapshot.todos.count
            snapshot.todos.append(Todo(
                id: id,
                title: draft.title,
                notes: draft.notes,
                isEvening: draft.when == .evening,
                tags: draft.tags,
                deadline: draft.deadline
            ))
            if let place = draft.place { move(index, to: place) }
            if !draft.checklist.isEmpty { edit(index, TodoEdit(appendChecklist: draft.checklist)) }
            broadcaster.send(())
        }
        return id
    }

    private func schedule(_ index: Int, _ when: TodoSchedule) {
        switch when {
        case .today: snapshot.todos[index].isEvening = false
        case .evening: snapshot.todos[index].isEvening = true
        case .tomorrow, .date, .someday: snapshot.todos.remove(at: index)
        }
    }

    private func edit(_ index: Int, _ edit: TodoEdit) {
        if let title = edit.title { snapshot.todos[index].title = title }
        if let notes = edit.notes { snapshot.todos[index].notes = notes }
        if let more = edit.appendNotes {
            let notes = snapshot.todos[index].notes
            snapshot.todos[index].notes = notes.isEmpty ? more : notes + "\n" + more
        }
        if let tags = edit.tags { snapshot.todos[index].tags = tags }
        if let items = edit.appendChecklist {
            snapshot.todos[index].checklistItems += items.map { ChecklistItem(title: $0) }
            let total = snapshot.todos[index].checklistItems.count
            let done = snapshot.todos[index].checklistItems.filter(\.isDone).count
            snapshot.todos[index].checklist = ChecklistProgress(done: done, total: total)
        }
        switch edit.deadline {
        case let .set(day): snapshot.todos[index].deadline = day
        case .clear: snapshot.todos[index].deadline = nil
        case nil: break
        }
    }

    private func move(_ index: Int, to place: TodoPlace) {
        var todo = snapshot.todos[index]
        let (project, area, heading): (ProjectID?, AreaID?, HeadingID?) = switch place {
        case .noProjectOrArea: (nil, nil, nil)
        case let .area(area): (nil, area, nil)
        case let .project(project, heading): (project, nil, heading)
        }
        if todo.projectID != project { todo.project = nil }
        if todo.areaID != area { todo.area = nil }
        if todo.headingID != heading { todo.heading = nil }
        todo.projectID = project
        todo.areaID = area
        todo.headingID = heading
        snapshot.todos[index] = todo
    }

    private func check() throws {
        switch failure {
        case .none: return
        case .unavailable: throw FixtureError.unavailable
        case .failing: throw FixtureError.simulatedFailure
        }
    }
}
