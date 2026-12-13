import DeckCore
import Foundation

public struct TodayList: Hashable, Sendable {
    public var day: Day
    public var today: [TodayItem]
    public var evening: [TodayItem]
    public var done: [TodayItem]

    public var order: [TodoID] { (today + evening + done).map(\.id) }
    public var openCount: Int { (today + evening).filter { !$0.isDone }.count }

    func item(_ id: TodoID) -> TodayItem? {
        (today + evening + done).first { $0.id == id }
    }

    static func build(
        _ snapshot: TodaySnapshot,
        overrides: [TodoID: TodoOverride],
        created: [LocalTodo],
        hidden: Set<TodoID>,
        lingering: Set<TodoID>,
        fresh: Set<TodoID>
    ) -> TodayList {
        let baseIDs = Set(snapshot.todos.map(\.id))
        let local = created
            .filter { !$0.isUndone && $0.showsInToday && !baseIDs.contains($0.id) }
            .map { local -> Todo in
                let todo = local.todo
                return overrides[local.id]?.todo ?? Todo(
                    id: local.id, title: todo.title, notes: todo.notes, isEvening: todo.isEvening, tags: todo.tags,
                    deadline: todo.deadline
                )
            }
        let todos = (local.reversed() + snapshot.todos)
            .filter { !hidden.contains($0.id) }
            .map { overrides[$0.id]?.todo ?? $0 }
        let items = todos.map { todo in
            TodayItem(
                todo: todo,
                isLingering: lingering.contains(todo.id),
                isFresh: fresh.contains(todo.id),
                hasNotes: !MeetingReference.split(todo.notes).notes.isEmpty
            )
        }
        let active = items.filter { !$0.isDone || $0.isLingering }
        return TodayList(
            day: snapshot.day,
            today: active.filter { !$0.todo.isEvening },
            evening: active.filter(\.todo.isEvening),
            done: items.filter { $0.isDone && !$0.isLingering }
        )
    }
}
