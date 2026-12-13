import DeckCore
import Foundation
import GRDB

extension ThingsTodoProvider: TodoLibrary {
    public func places() async throws -> Places {
        let today = Day(now(), calendar: calendar)
        let (emptyAreas, projectRows, headings) = try await database().read { db in
            let areas = try Row.fetchAll(db, sql: ThingsLibrarySQL.areas).map { row in
                Area(id: AreaID(row["uuid"] as String), title: row["title"] ?? "")
            }
            var headings: [String: [Heading]] = [:]
            for row in try Row.fetchAll(db, sql: ThingsLibrarySQL.openHeadings) {
                let heading = Heading(id: HeadingID(row["uuid"] as String), title: row["title"] ?? "")
                headings[row["project"] as String, default: []].append(heading)
            }
            return (areas, try ThingsProjectRow.fetchAll(db, sql: ThingsLibrarySQL.openProjects), headings)
        }
        let projects = projectRows.map { $0.project(headings: headings[$0.uuid] ?? [], today: today) }
        let areas = emptyAreas.map { area in
            Area(id: area.id, title: area.title, projects: projects.filter { $0.areaID == area.id })
        }
        let areaIDs = Set(areas.map(\.id))
        return Places(areas: areas, projectsWithoutArea: projects.filter { $0.areaID.map(areaIDs.contains) != true })
    }

    public func todos(matching query: TodoQuery) async throws -> [Todo] {
        if query.ids == nil, query.list == .today {
            return try await today().todos.filter { Self.matches($0, query) }
        }
        let today = Day(now(), calendar: calendar)
        let built = ThingsTodoQuerySQL(query, today: today, calendar: calendar)
        var rows = try await database().read { db in
            var rows = try ThingsTodoRow.fetchAll(db, sql: built.sql, arguments: built.arguments)
            try Self.attachDetails(to: &rows, in: db)
            return rows
        }
        if let ids = query.ids {
            let order = Dictionary(ids.enumerated().map { ($1.rawValue, $0) }) { first, _ in first }
            rows.sort { (order[$0.uuid] ?? 0) < (order[$1.uuid] ?? 0) }
        } else if query.list == .upcoming {
            let packed = ThingsPackedDate.encode(today)
            rows = rows.enumerated()
                .sorted { ($0.element.upcomingDate(after: packed), $0.offset) < ($1.element.upcomingDate(after: packed), $1.offset) }
                .map(\.element)
        }
        return rows.map { $0.todo(today: today, calendar: calendar) }
    }

    private static func matches(_ todo: Todo, _ query: TodoQuery) -> Bool {
        if let project = query.project, todo.projectID != project { return false }
        if let area = query.area, todo.areaID != area { return false }
        if let tag = query.tag, !todo.tags.contains(where: { $0.caseInsensitiveCompare(tag) == .orderedSame }) { return false }
        if let search = query.search?.trimmingCharacters(in: .whitespacesAndNewlines), !search.isEmpty {
            return todo.title.localizedCaseInsensitiveContains(search) || todo.notes.localizedCaseInsensitiveContains(search)
        }
        return true
    }
}
