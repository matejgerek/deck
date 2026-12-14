import DeckCore
import Foundation

extension FixtureTodoProvider {
    static let logbookLimit = 100

    func normalize(_ when: TodoSchedule) -> TodoSchedule {
        switch when {
        case .tomorrow: .date(day.adding(days: 1, calendar: calendar) ?? day)
        case let .date(date) where date <= day: .today
        default: when
        }
    }

    func isInToday(_ todo: Todo) -> Bool {
        guard !logged.contains(todo.id) else { return false }
        switch todo.when {
        case .today, .evening: return true
        case let .date(date): return date <= day
        case .tomorrow, .anytime, .someday, nil: return false
        }
    }

    func list(_ list: TodoList?, days: Int) -> [Todo] {
        let open = todos.filter { $0.status == .open }
        switch list {
        case .inbox: return open.filter { inbox.contains($0.id) }
        case .today: return todos.filter(isInToday)
        case .upcoming:
            let end = day.adding(days: max(days, 0), calendar: calendar) ?? day
            return open
                .compactMap { todo in upcomingDate(todo, end: end).map { (todo, $0) } }
                .enumerated()
                .sorted { ($0.element.1, $0.offset) < ($1.element.1, $1.offset) }
                .map(\.element.0)
        case .anytime:
            return open.filter { todo in
                !inbox.contains(todo.id) && todo.when != .someday && (todo.when == nil || isInToday(todo))
                    && project(of: todo)?.when != .someday
            }
        case .someday: return open.filter { $0.when == .someday }
        case .logbook:
            let done = todos.filter { $0.status != .open }
            let fallback = day.start(in: calendar) ?? Date(timeIntervalSince1970: 0)
            return Array(done.sorted { ($0.modified ?? fallback) > ($1.modified ?? fallback) }.prefix(Self.logbookLimit))
        case nil: return open
        }
    }

    func matches(_ todo: Todo, _ query: TodoQuery) -> Bool {
        if let project = query.project, todo.projectID != project { return false }
        if let area = query.area, todo.areaID != area, project(of: todo)?.areaID != area { return false }
        if let tag = query.tag, !todo.tags.contains(where: { $0.caseInsensitiveCompare(tag) == .orderedSame }) { return false }
        if let search = query.search?.trimmingCharacters(in: .whitespacesAndNewlines), !search.isEmpty {
            return todo.title.localizedCaseInsensitiveContains(search) || todo.notes.localizedCaseInsensitiveContains(search)
        }
        return true
    }

    func project(of todo: Todo) -> Project? {
        todo.projectID.flatMap { id in projects.first { $0.id == id } }
    }

    private func upcomingDate(_ todo: Todo, end: Day) -> Day? {
        var dates: [Day] = []
        if case let .date(date) = todo.when { dates.append(date) }
        if let deadline = todo.deadline { dates.append(deadline) }
        return dates.filter { $0 > day && $0 <= end }.min()
    }
}
