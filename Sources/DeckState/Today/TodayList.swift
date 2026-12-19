import DeckCore
import Foundation

public struct TodayList: Hashable, Sendable {
    public var day: Day
    public var now: [TodayItem]
    public var groups: [ProjectGroup]
    public var older: [TodayItem]
    public var done: [TodayItem]

    public var open: [TodayItem] { now + groups.flatMap(\.items) + older }
    public var order: [TodoID] { (open + done).map(\.id) }
    public var openCount: Int { open.filter { !$0.isDone }.count }
    public var nowCount: Int { now.filter { !$0.isDone }.count }

    func item(_ id: TodoID) -> TodayItem? {
        (open + done).first { $0.id == id }
    }

    static let olderAfter: TimeInterval = 14 * 24 * 60 * 60
    static let newFor: TimeInterval = 3 * 24 * 60 * 60

    static func build(_ snapshot: TodaySnapshot, parts: TodayListParts) -> TodayList {
        let baseIDs = Set(snapshot.todos.map(\.id))
        let local = parts.created
            .filter { !$0.isUndone && $0.showsOnBoard && !baseIDs.contains($0.id) }
            .map { local -> Todo in
                if let override = parts.overrides[local.id]?.item { return override }
                return local.todo.with(id: local.id)
            }
        let todos = (local.reversed() + snapshot.todos)
            .filter { !parts.hidden.contains($0.id) }
            .map { parts.overrides[$0.id]?.item ?? $0 }
            .filter { parts.isInScope($0) }
        let items = todos.map { todo in
            TodayItem(
                todo: todo,
                isLingering: parts.lingering.contains(todo.id),
                isFresh: parts.fresh.contains(todo.id),
                hasNotes: !MeetingReference.split(todo.notes).notes.isEmpty,
                isNew: todo.created.map { parts.moment.timeIntervalSince($0) < newFor } ?? false
            )
        }
        let active = items.filter { !$0.isDone || $0.isLingering }
        let now = active.filter { $0.todo.isInToday && !$0.todo.isEvening } + active.filter { $0.todo.isInToday && $0.todo.isEvening }
        let rest = active.filter { !$0.todo.isInToday }
        let older = rest.filter { isOlder($0, at: parts.moment) }
        let olderIDs = Set(older.map(\.id))
        let grouped = rest.filter { !olderIDs.contains($0.id) }
        return TodayList(
            day: snapshot.day,
            now: now,
            groups: ProjectGroup.make(grouped, now: now, day: snapshot.day, areaOf: parts.areaOf),
            older: older.sorted { ($0.todo.modified ?? .distantPast) > ($1.todo.modified ?? .distantPast) },
            done: items.filter { $0.isDone && !$0.isLingering }
        )
    }

    private static func isOlder(_ item: TodayItem, at moment: Date) -> Bool {
        guard item.todo.deadline == nil, !item.isFresh, !item.isLingering else { return false }
        guard let touched = item.todo.modified ?? item.todo.created else { return false }
        return moment.timeIntervalSince(touched) > olderAfter
    }
}
