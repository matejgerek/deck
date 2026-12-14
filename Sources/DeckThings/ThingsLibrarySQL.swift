import Foundation

enum ThingsLibrarySQL {
    static let areas = """
        SELECT uuid, title FROM TMArea
        WHERE visible IS NULL OR visible != 0
        ORDER BY "index"
        """

    static let openProjects = """
        SELECT p.uuid, p.title, p.notes, p.status, p.area, p.start, p.startDate, p.startBucket, p.deadline,
               COALESCE(counts.openTodos, 0) AS openTodos
        FROM TMTask p
        LEFT JOIN (
            SELECT COALESCE(c.project, ch.project) AS projectID, COUNT(*) AS openTodos
            FROM TMTask c
            LEFT JOIN TMTask ch ON ch.uuid = c.heading
            WHERE c.type = 0 AND c.trashed = 0 AND c.status = 0 AND c.rt1_recurrenceRule IS NULL
              AND COALESCE(c.project, ch.project) IS NOT NULL
            GROUP BY projectID
        ) counts ON counts.projectID = p.uuid
        WHERE p.type = 1 AND p.status = 0 AND p.trashed = 0
        ORDER BY p."index"
        """

    static let openHeadings = """
        SELECT h.uuid, h.title, h.project
        FROM TMTask h
        JOIN TMTask p ON p.uuid = h.project
        WHERE h.type = 2 AND h.status = 0 AND h.trashed = 0 AND p.type = 1 AND p.status = 0 AND p.trashed = 0
        ORDER BY h."index"
        """

    static let headingsOfProject = """
        SELECT uuid FROM TMTask WHERE type = 2 AND trashed = 0 AND project = ? ORDER BY "index"
        """

    static let openTodoCount = "SELECT (\(openTodoCountExpression("?")))"

    private static func openTodoCountExpression(_ project: String) -> String {
        """
        SELECT COUNT(*) FROM TMTask c
        LEFT JOIN TMTask ch ON ch.uuid = c.heading
        WHERE c.type = 0 AND c.trashed = 0 AND c.status = 0 AND c.rt1_recurrenceRule IS NULL
          AND COALESCE(c.project, ch.project) = \(project)
        """
    }
}
