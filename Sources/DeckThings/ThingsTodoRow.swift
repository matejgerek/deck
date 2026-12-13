import DeckCore
import Foundation

struct ThingsTodoRow: Hashable, Sendable {
    enum Status: Int, Sendable {
        case open = 0
        case canceled = 2
        case completed = 3
    }

    var uuid: String
    var title: String
    var notes: String
    var isProject: Bool
    var status: Status
    var start: Int
    var startDate: Int?
    var isEvening: Bool
    var deadline: Int?
    var reminderTime: Int?
    var todayIndex: Int
    var todayReference: Int?
    var position: Int
    var stopDate: Date?
    var checklistTotal: Int
    var checklistOpen: Int
    var projectTitle: String?
    var projectPosition: Int?
    var projectIsOpen: Bool
    var areaTitle: String?
    var areaPosition: Int?
    var created: Date?
    var modified: Date?
    var repeats = false
    var headingTitle: String?
    var projectID: String?
    var areaID: String?
    var headingID: String?
    var isTemplate = false
    var nextInstanceStart: Int?
    var tags: [String] = []
    var checklistItems: [ChecklistItem] = []
}
