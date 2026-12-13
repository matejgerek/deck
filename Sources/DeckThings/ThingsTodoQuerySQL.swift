import DeckCore
import Foundation
import GRDB

struct ThingsTodoQuerySQL {
    static let logbookLimit = 100

    private(set) var sql = ThingsSQL.todoSelect
    private(set) var arguments = StatementArguments()
    private var conditions = ["t.trashed = 0", "t.type IN (0, 1)"]

    init(_ query: TodoQuery, today: Day, calendar: Calendar) {
        let packedToday = ThingsPackedDate.encode(today)
        if let ids = query.ids {
            add("t.uuid IN (\(Self.marks(ids.count)))", ids.map(\.rawValue))
        } else {
            let end = ThingsPackedDate.encode(today.adding(days: max(query.days, 0), calendar: calendar) ?? today)
            addList(query.list, today: packedToday, end: end)
            addFilters(query)
        }
        sql += "\nWHERE " + conditions.joined(separator: "\n  AND ")
        sql += "\n" + Self.order(query.ids == nil ? query.list : nil)
    }

    private mutating func addList(_ list: TodoList?, today: Int, end: Int) {
        let openProject = "(p.uuid IS NULL OR (p.status = 0 AND p.trashed = 0))"
        switch list {
        case .inbox:
            add("t.type = 0 AND t.status = 0 AND t.start = 0 AND t.rt1_recurrenceRule IS NULL")
        case .anytime:
            add("t.type = 0 AND t.status = 0 AND t.start = 1 AND t.rt1_recurrenceRule IS NULL")
            add("(p.uuid IS NULL OR (p.status = 0 AND p.trashed = 0 AND p.start = 1))")
        case .someday:
            add("t.status = 0 AND t.start = 2 AND t.startDate IS NULL AND t.rt1_recurrenceRule IS NULL AND \(openProject)")
        case .upcoming:
            add("t.status = 0 AND \(openProject)")
            add(
                """
                ((t.rt1_recurrenceRule IS NULL
                  AND ((t.startDate > ? AND t.startDate <= ?) OR (t.deadline > ? AND t.deadline <= ?)))
                 OR (t.rt1_recurrenceRule IS NOT NULL AND COALESCE(t.rt1_instanceCreationPaused, 0) = 0
                  AND t.rt1_nextInstanceStartDate > ? AND t.rt1_nextInstanceStartDate <= ?))
                """,
                [today, end, today, end, today, end]
            )
        case .logbook:
            add("t.status IN (2, 3) AND t.rt1_recurrenceRule IS NULL")
        case .today, nil:
            add("t.type = 0 AND t.status = 0 AND t.rt1_recurrenceRule IS NULL AND \(openProject)")
        }
    }

    private mutating func addFilters(_ query: TodoQuery) {
        if let project = query.project { add("p.uuid = ?", [project.rawValue]) }
        if let area = query.area { add("COALESCE(a.uuid, pa.uuid) = ?", [area.rawValue]) }
        if let tag = query.tag {
            add(
                """
                EXISTS (SELECT 1 FROM TMTaskTag tt JOIN TMTag tg ON tg.uuid = tt.tags
                        WHERE tt.tasks = t.uuid AND tg.title = ? COLLATE NOCASE)
                """,
                [tag]
            )
        }
        if let search = query.search?.trimmingCharacters(in: .whitespacesAndNewlines), !search.isEmpty {
            let pattern = "%" + Self.escapeLike(search) + "%"
            add("(t.title LIKE ? ESCAPE '\\' OR t.notes LIKE ? ESCAPE '\\')", [pattern, pattern])
        }
    }

    private mutating func add(_ condition: String, _ values: [any DatabaseValueConvertible] = []) {
        conditions.append(condition)
        for value in values { arguments += [value] }
    }

    private static func order(_ list: TodoList?) -> String {
        switch list {
        case .inbox: "ORDER BY t.\"index\""
        case .logbook: "ORDER BY t.stopDate DESC LIMIT \(logbookLimit)"
        default: "ORDER BY COALESCE(areaPosition, -1), COALESCE(projectPosition, -1), COALESCE(h.\"index\", -1), t.\"index\""
        }
    }

    static func marks(_ count: Int) -> String {
        Array(repeating: "?", count: count).joined(separator: ", ")
    }

    private static func escapeLike(_ text: String) -> String {
        text.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "%", with: "\\%")
            .replacingOccurrences(of: "_", with: "\\_")
    }
}
