import Foundation

enum ThingsSQL {
    static let todoSelect = """
        SELECT t.uuid, t.title, t.notes, t.type, t.status, t.start, t.startDate, t.startBucket, t.deadline,
               t.reminderTime, t.todayIndex, t.todayIndexReferenceDate, t."index" AS position, t.stopDate,
               t.checklistItemsCount, t.openChecklistItemsCount, t.creationDate, t.userModificationDate,
               t.rt1_repeatingTemplate IS NOT NULL AS repeats, t.rt1_recurrenceRule IS NOT NULL AS isTemplate,
               t.rt1_nextInstanceStartDate AS nextInstanceStart, h.title AS headingTitle, t.heading AS headingID,
               p.uuid AS projectID, p.title AS projectTitle, p."index" AS projectPosition, p.status AS projectStatus,
               p.trashed AS projectTrashed, COALESCE(a.uuid, pa.uuid) AS areaID, COALESCE(a.title, pa.title) AS areaTitle,
               CASE WHEN a.uuid IS NOT NULL THEN a."index" ELSE pa."index" END AS areaPosition
        FROM TMTask t
        LEFT JOIN TMTask h ON h.uuid = t.heading
        LEFT JOIN TMTask p ON p.uuid = COALESCE(t.project, h.project)
        LEFT JOIN TMArea a ON a.uuid = t.area
        LEFT JOIN TMArea pa ON pa.uuid = p.area
        """

    static let todayCandidates = todoSelect + """

        WHERE t.trashed = 0
          AND t.type IN (0, 1)
          AND t.rt1_recurrenceRule IS NULL
          AND ((t.startDate IS NOT NULL AND t.startDate <= :today AND t.start IN (1, 2))
               OR (t.deadline IS NOT NULL AND t.deadline <= :today))
          AND (t.status = 0 OR (t.status IN (2, 3) AND t.stopDate >= :dayStart))
        """

    static let anytimeTodos = todoSelect + """

        WHERE t.trashed = 0
          AND t.type = 0
          AND t.status = 0
          AND t.start = 1
          AND t.startDate IS NULL
          AND t.rt1_recurrenceRule IS NULL
          AND (p.uuid IS NULL OR (
            p.status = 0 AND p.trashed = 0
            AND (p.start = 1 OR (p.start = 2 AND p.startDate IS NOT NULL AND p.startDate <= :today))
          ))
        """

    static let groupTodayByParent = "SELECT groupTodayByParent FROM TMSettings LIMIT 1"

    static let authToken = "SELECT uriSchemeAuthenticationToken FROM TMSettings LIMIT 1"

    static let todoState = """
        SELECT uuid, type, title, notes, status, trashed, start, startDate, startBucket, deadline, reminderTime,
               project, area, heading
        FROM TMTask
        WHERE uuid = ?
        """

    static let todoTags = """
        SELECT tg.title
        FROM TMTaskTag tt
        JOIN TMTag tg ON tg.uuid = tt.tags
        WHERE tt.tasks = ?
        """

    static let tagTitles = "SELECT title FROM TMTag"

    static let checklistTitles = """
        SELECT title FROM TMChecklistItem WHERE task = ? ORDER BY "index"
        """

    static let itemsTitled = """
        SELECT uuid FROM TMTask
        WHERE title = ? AND type = ? AND trashed = 0
        ORDER BY creationDate DESC
        """

    static let untrashedTodosWithTitlePrefix = """
        SELECT COUNT(*) FROM TMTask WHERE trashed = 0 AND type IN (0, 1) AND substr(title, 1, length(?1)) = ?1
        """

    static let untrashedWithTitlePrefix = """
        SELECT uuid FROM TMTask WHERE trashed = 0 AND type IN (0, 1) AND substr(title, 1, length(?1)) = ?1 ORDER BY type
        """

    static let firstTagTitle = "SELECT title FROM TMTag ORDER BY \"index\" LIMIT 1"

    static func checklistItems(forTodoCount count: Int) -> String {
        let marks = Array(repeating: "?", count: count).joined(separator: ", ")
        return """
            SELECT task AS todo, title, status
            FROM TMChecklistItem
            WHERE task IN (\(marks))
            ORDER BY "index"
            """
    }

    static func tags(forTodoCount count: Int) -> String {
        let marks = Array(repeating: "?", count: count).joined(separator: ", ")
        return """
            SELECT tt.tasks AS todo, tg.title AS title
            FROM TMTaskTag tt
            JOIN TMTag tg ON tg.uuid = tt.tags
            WHERE tt.tasks IN (\(marks))
            ORDER BY tg."index"
            """
    }
}
