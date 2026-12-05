import Foundation

public struct TodaySnapshot: Hashable, Sendable, Codable {
    public var day: Day
    public var todos: [Todo]

    public init(day: Day, todos: [Todo]) {
        self.day = day
        self.todos = todos
    }

    public var today: [Todo] { todos.filter { $0.status == .open && !$0.isEvening } }
    public var evening: [Todo] { todos.filter { $0.status == .open && $0.isEvening } }
    public var done: [Todo] { todos.filter { $0.status != .open } }
}
