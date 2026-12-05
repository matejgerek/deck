import DeckCore
import Foundation
import GRDB
import os

public actor ThingsTodoProvider: TodoProvider {
    private let locator: ThingsDatabaseLocator
    private let calendar: Calendar
    private let now: @Sendable () -> Date
    private let broadcaster = Broadcaster<Void>()
    private let watcher: FolderWatcher?
    private let log = Logger(subsystem: "com.matejgerek.deck", category: "Things")
    private var queue: DatabaseQueue?

    public init(
        locator: ThingsDatabaseLocator = ThingsDatabaseLocator(),
        calendar: Calendar = .current,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.locator = locator
        self.calendar = calendar
        self.now = now
        let broadcaster = broadcaster
        watcher = locator.databaseFolder().flatMap { folder in
            FolderWatcher(folder: folder, latency: 0.1, debounce: 0.25) { broadcaster.send(()) }
        }
    }

    public nonisolated var changes: AsyncStream<Void> { broadcaster.stream() }

    public var health: Health {
        guard locator.databaseFile() != nil else {
            return .unavailable(
                reason: "Things database not found",
                fix: HealthFix(title: "Open Things", url: URL(string: "things:///show?id=today"))
            )
        }
        do {
            _ = try database()
            return .ok
        } catch {
            return .unavailable(
                reason: "Can't read the Things database",
                fix: HealthFix(
                    title: "Allow Deck to read other apps' data",
                    url: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")
                )
            )
        }
    }

    public func today() async throws -> TodaySnapshot {
        let date = now()
        let day = Day(date, calendar: calendar)
        let dayStart = calendar.startOfDay(for: date)
        let (rows, grouped) = try await database().read { db in
            let grouped = try Bool.fetchOne(db, sql: ThingsSQL.groupTodayByParent) ?? false
            let arguments: StatementArguments = ["dayStart": dayStart.timeIntervalSince1970]
            var rows = try ThingsTodoRow.fetchAll(db, sql: ThingsSQL.todayCandidates, arguments: arguments)
            let ids = rows.map(\.uuid)
            guard !ids.isEmpty else { return (rows, grouped) }
            var tags: [String: [String]] = [:]
            for row in try Row.fetchAll(db, sql: ThingsSQL.tags(forTodoCount: ids.count), arguments: StatementArguments(ids)) {
                tags[row["todo"], default: []].append(row["title"])
            }
            for index in rows.indices {
                rows[index].tags = tags[rows[index].uuid] ?? []
            }
            return (rows, grouped)
        }
        let rule = ThingsTodayRule(
            day: day,
            dayStart: dayStart,
            calendar: calendar,
            order: ThingsTodayOrder(groupedByParent: grouped)
        )
        return TodaySnapshot(day: day, todos: rule.todos(from: rows))
    }

    public func apply(_ mutation: TodoMutation, to todo: TodoID) async throws {
        throw ThingsError.notImplemented
    }

    public func create(_ draft: TodoDraft) async throws -> TodoID {
        throw ThingsError.notImplemented
    }

    private func database() throws -> DatabaseQueue {
        if let queue { return queue }
        guard let file = locator.databaseFile() else { throw ThingsError.databaseNotFound }
        var configuration = Configuration()
        configuration.readonly = true
        configuration.label = "Things"
        let queue = try DatabaseQueue(path: file.path(percentEncoded: false), configuration: configuration)
        log.info("Opened the Things database read-only")
        self.queue = queue
        return queue
    }
}
