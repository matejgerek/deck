import DeckCore
import Foundation
import GRDB

struct ThingsProjectRow: Hashable, Sendable, FetchableRecord {
    var uuid: String
    var title: String
    var notes: String
    var area: String?
    var start: Int
    var startDate: Int?
    var isEvening: Bool
    var deadline: Int?
    var openTodos: Int

    init(row: Row) {
        uuid = row["uuid"]
        title = row["title"] ?? ""
        notes = row["notes"] ?? ""
        area = row["area"]
        start = row["start"] ?? 0
        startDate = row["startDate"]
        isEvening = (row["startBucket"] as Int?) == 1
        deadline = row["deadline"]
        openTodos = row["openTodos"] ?? 0
    }

    func project(headings: [Heading], today: Day) -> Project {
        Project(
            id: ProjectID(uuid),
            title: title,
            notes: notes,
            status: .open,
            areaID: area.map { AreaID($0) },
            when: ThingsSchedule.decode(
                start: start,
                startDate: startDate,
                isEvening: isEvening,
                today: ThingsPackedDate.encode(today)
            ),
            deadline: deadline.flatMap(ThingsPackedDate.decode),
            openTodos: openTodos,
            headings: headings
        )
    }
}
