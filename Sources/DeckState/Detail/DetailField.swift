import Foundation

public enum DetailField: Hashable, Sendable {
    case title
    case notes
    case checklist
    case when
    case project
    case deadline
    case tags
    case meeting

    var verb: String {
        switch self {
        case .title: "Rename"
        case .notes: "Edit notes"
        case .checklist: "Add item"
        case .when: "Reschedule"
        case .project: "Change"
        case .deadline: "Set deadline"
        case .tags: "Edit tags"
        case .meeting: "Open meeting"
        }
    }
}
