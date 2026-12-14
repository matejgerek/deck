import DeckCore
import Foundation
import GRDB
import os

public actor ThingsTodoProvider: TodoProvider {
    let locator: ThingsDatabaseLocator
    let calendar: Calendar
    let now: @Sendable () -> Date
    let tokenSource: @Sendable () -> String?
    let log = Logger(subsystem: "com.matejgerek.deck", category: "Things")
    private let broadcaster = Broadcaster<Void>()
    private var watcher: FolderWatcher?
    private var queue: DatabaseQueue?
    var createChain: Task<Void, Never>?
    var claimedIDs: Set<String> = []

    public init(
        locator: ThingsDatabaseLocator = ThingsDatabaseLocator(),
        authToken: @escaping @Sendable () -> String? = { nil },
        calendar: Calendar = .current,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.locator = locator
        self.calendar = calendar
        self.now = now
        tokenSource = authToken
        watcher = Self.makeWatcher(locator: locator, broadcaster: broadcaster)
    }

    private static func makeWatcher(locator: ThingsDatabaseLocator, broadcaster: Broadcaster<Void>) -> FolderWatcher? {
        locator.databaseFolder().flatMap { folder in
            FolderWatcher(folder: folder, latency: 0.1, debounce: 0.25) { broadcaster.send(()) }
        }
    }

    public nonisolated var changes: AsyncStream<Void> { broadcaster.stream() }

    public var health: Health {
        get async {
            switch locator.access() {
            case .readable:
                if watcher == nil { watcher = Self.makeWatcher(locator: locator, broadcaster: broadcaster) }
            case .blocked:
                return .unavailable(reason: "Deck can't read Things yet", fix: .inSettings("Open Settings"))
            case .notInstalled:
                return .unavailable(
                    reason: "Things 3 isn't installed",
                    fix: HealthFix(title: "Get Things 3", url: URL(string: "https://culturedcode.com/things/"))
                )
            case .notOpened:
                return .unavailable(
                    reason: "Things 3 hasn't been opened on this Mac yet",
                    fix: HealthFix(title: "Open Things", url: URL(string: "things:///show?id=today"))
                )
            }
            let token: String?
            do {
                token = try await storedAuthToken() ?? tokenOverride
            } catch {
                return .unavailable(
                    reason: "Can't read the Things database",
                    fix: HealthFix(
                        title: "Allow Deck to read other apps' data",
                        url: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")
                    )
                )
            }
            guard token != nil else {
                return .degraded(reason: "Things URLs are off. Turn on Things › Settings › General › Enable Things URLs")
            }
            return .ok
        }
    }

    public func today() async throws -> TodaySnapshot {
        let date = now()
        let day = Day(date, calendar: calendar)
        let dayStart = calendar.startOfDay(for: date)
        let todayPacked = ThingsPackedDate.encode(day)
        let (rows, grouped) = try await database().read { db in
            let grouped = try Bool.fetchOne(db, sql: ThingsSQL.groupTodayByParent) ?? false
            let arguments: StatementArguments = ["dayStart": dayStart.timeIntervalSince1970, "today": todayPacked]
            var rows = try ThingsTodoRow.fetchAll(db, sql: ThingsSQL.todayCandidates, arguments: arguments)
            try Self.attachDetails(to: &rows, in: db)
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

    public func openWork() async throws -> TodaySnapshot {
        let date = now()
        let day = Day(date, calendar: calendar)
        let dayStart = calendar.startOfDay(for: date)
        let todayPacked = ThingsPackedDate.encode(day)
        let (todayRows, anytimeRows, grouped) = try await database().read { db in
            let grouped = try Bool.fetchOne(db, sql: ThingsSQL.groupTodayByParent) ?? false
            var todayRows = try ThingsTodoRow.fetchAll(
                db,
                sql: ThingsSQL.todayCandidates,
                arguments: ["dayStart": dayStart.timeIntervalSince1970, "today": todayPacked]
            )
            let todayIDs = Set(todayRows.map(\.uuid))
            var anytimeRows = try ThingsTodoRow.fetchAll(
                db,
                sql: ThingsSQL.anytimeTodos,
                arguments: ["today": todayPacked]
            ).filter { !todayIDs.contains($0.uuid) }
            try Self.attachDetails(to: &todayRows, in: db)
            try Self.attachDetails(to: &anytimeRows, in: db)
            return (todayRows, anytimeRows, grouped)
        }
        let rule = ThingsTodayRule(
            day: day,
            dayStart: dayStart,
            calendar: calendar,
            order: ThingsTodayOrder(groupedByParent: grouped)
        )
        let inToday = rule.todos(from: todayRows)
        let seen = Set(inToday.map(\.id))
        let anytime = anytimeRows.map { $0.todo(today: day, calendar: calendar) }.filter { !seen.contains($0.id) }
        return TodaySnapshot(day: day, todos: inToday + anytime)
    }

    var tokenOverride: String? {
        tokenSource().flatMap { $0.isEmpty ? nil : $0 }
    }

    func authToken() async throws -> String? {
        if let tokenOverride { return tokenOverride }
        return try await storedAuthToken()
    }

    private func storedAuthToken() async throws -> String? {
        let stored = try await database().read { try String.fetchOne($0, sql: ThingsSQL.authToken) }
        return stored.flatMap { $0.isEmpty ? nil : $0 }
    }

    func state(of id: String) async throws -> ThingsTodoState? {
        try await database().read { db in
            guard var state = try ThingsTodoState.fetchOne(db, sql: ThingsSQL.todoState, arguments: [id]) else { return nil }
            state.tags = try String.fetchAll(db, sql: ThingsSQL.todoTags, arguments: [id])
            state.checklist = try String.fetchAll(db, sql: ThingsSQL.checklistTitles, arguments: [id])
            return state
        }
    }

    func ids(titled title: String, isProject: Bool = false) async throws -> [String] {
        try await database().read {
            try String.fetchAll($0, sql: ThingsSQL.itemsTitled, arguments: [title, isProject ? 1 : 0])
        }
    }

    func openTodoCount(inProject id: String) async throws -> Int {
        try await database().read { try Int.fetchOne($0, sql: ThingsLibrarySQL.openTodoCount, arguments: [id]) ?? 0 }
    }

    func headingIDs(ofProject id: String) async throws -> [String] {
        try await database().read { try String.fetchAll($0, sql: ThingsLibrarySQL.headingsOfProject, arguments: [id]) }
    }

    func tagTitles() async throws -> [String] {
        try await database().read { try String.fetchAll($0, sql: ThingsSQL.tagTitles) }
    }

    func firstTagTitle() async throws -> String? {
        try await database().read { try String.fetchOne($0, sql: ThingsSQL.firstTagTitle) }
    }

    func untrashedIDs(titlePrefix: String) async throws -> [String] {
        try await database().read { try String.fetchAll($0, sql: ThingsSQL.untrashedWithTitlePrefix, arguments: [titlePrefix]) }
    }

    func untrashedCount(titlePrefix: String) async throws -> Int {
        try await database().read {
            try Int.fetchOne($0, sql: ThingsSQL.untrashedTodosWithTitlePrefix, arguments: [titlePrefix]) ?? 0
        }
    }

    func database() throws -> DatabaseQueue {
        if let queue { return queue }
        guard let file = locator.databaseFile() else { throw ThingsError.databaseNotFound }
        var configuration = Configuration()
        configuration.readonly = true
        configuration.label = "Things"
        do {
            let queue = try DatabaseQueue(path: file.path(percentEncoded: false), configuration: configuration)
            log.info("Opened the Things database read-only")
            self.queue = queue
            return queue
        } catch {
            log.error("Couldn't open the Things database: \(String(describing: error), privacy: .public)")
            throw ThingsError.databaseUnreadable
        }
    }

    static func attachDetails(to rows: inout [ThingsTodoRow], in db: Database) throws {
        let ids = rows.map(\.uuid)
        guard !ids.isEmpty else { return }
        let chunkSize = 500
        var tags: [String: [String]] = [:]
        for start in stride(from: 0, to: ids.count, by: chunkSize) {
            let chunk = Array(ids[start..<min(start + chunkSize, ids.count)])
            for row in try Row.fetchAll(db, sql: ThingsSQL.tags(forTodoCount: chunk.count), arguments: StatementArguments(chunk)) {
                tags[row["todo"], default: []].append(row["title"])
            }
        }
        let checklistIDs = rows.filter { $0.checklistTotal > 0 }.map(\.uuid)
        var items: [String: [ChecklistItem]] = [:]
        for start in stride(from: 0, to: checklistIDs.count, by: chunkSize) {
            let chunk = Array(checklistIDs[start..<min(start + chunkSize, checklistIDs.count)])
            let checklistSQL = ThingsSQL.checklistItems(forTodoCount: chunk.count)
            for row in try Row.fetchAll(db, sql: checklistSQL, arguments: StatementArguments(chunk)) {
                let item = ChecklistItem(title: row["title"] ?? "", isDone: (row["status"] as Int? ?? 0) != 0)
                items[row["todo"], default: []].append(item)
            }
        }
        for index in rows.indices {
            rows[index].tags = tags[rows[index].uuid] ?? []
            rows[index].checklistItems = items[rows[index].uuid] ?? []
        }
    }
}
