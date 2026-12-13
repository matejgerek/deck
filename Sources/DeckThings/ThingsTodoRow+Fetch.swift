import Foundation
import GRDB

extension ThingsTodoRow: FetchableRecord {
    init(row: Row) {
        let projectExists = row["projectStatus"] as Int? != nil
        let isTemplate = (row["isTemplate"] as Int?) == 1
        self.init(
            uuid: row["uuid"],
            title: row["title"] ?? "",
            notes: row["notes"] ?? "",
            isProject: (row["type"] as Int?) == 1,
            status: Status(rawValue: row["status"] ?? 0) ?? .open,
            start: row["start"] ?? 0,
            startDate: row["startDate"],
            isEvening: (row["startBucket"] as Int?) == 1,
            deadline: row["deadline"],
            reminderTime: row["reminderTime"],
            todayIndex: row["todayIndex"] ?? 0,
            todayReference: row["todayIndexReferenceDate"],
            position: row["position"] ?? 0,
            stopDate: (row["stopDate"] as Double?).map(Date.init(timeIntervalSince1970:)),
            checklistTotal: row["checklistItemsCount"] ?? 0,
            checklistOpen: row["openChecklistItemsCount"] ?? 0,
            projectTitle: row["projectTitle"],
            projectPosition: projectExists ? row["projectPosition"] ?? 0 : nil,
            projectIsOpen: !projectExists || ((row["projectStatus"] as Int?) == 0 && (row["projectTrashed"] as Int?) == 0),
            areaTitle: row["areaTitle"],
            areaPosition: row["areaPosition"],
            created: (row["creationDate"] as Double?).map(Date.init(timeIntervalSince1970:)),
            modified: (row["userModificationDate"] as Double?).map(Date.init(timeIntervalSince1970:)),
            repeats: (row["repeats"] as Int?) == 1 || isTemplate,
            headingTitle: row["headingTitle"],
            projectID: row["projectID"],
            areaID: row["areaID"],
            headingID: row["headingID"],
            isTemplate: isTemplate,
            nextInstanceStart: row["nextInstanceStart"]
        )
    }
}
