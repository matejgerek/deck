import Foundation
import GRDB

struct ThingsTodoState: Hashable, Sendable {
    var uuid: String
    var isProject: Bool
    var title: String
    var notes: String
    var status: ThingsTodoRow.Status
    var trashed: Bool
    var start: Int
    var startDate: Int?
    var isEvening: Bool
    var deadline: Int?
    var reminderTime: Int?
    var tags: [String] = []
    var checklist: [String] = []
}

extension ThingsTodoState: FetchableRecord {
    init(row: Row) {
        self.init(
            uuid: row["uuid"],
            isProject: (row["type"] as Int?) == 1,
            title: row["title"] ?? "",
            notes: row["notes"] ?? "",
            status: ThingsTodoRow.Status(rawValue: row["status"] ?? 0) ?? .open,
            trashed: (row["trashed"] as Int?) == 1,
            start: row["start"] ?? 0,
            startDate: row["startDate"],
            isEvening: (row["startBucket"] as Int?) == 1,
            deadline: row["deadline"],
            reminderTime: row["reminderTime"]
        )
    }
}
