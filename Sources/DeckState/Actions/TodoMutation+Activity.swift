import DeckCore
import Foundation

extension TodoMutation {
    var activityName: String {
        switch self {
        case .complete: "complete"
        case .reopen: "reopen"
        case .cancel: "cancel"
        case .schedule: "schedule"
        case .edit: "edit"
        case .move: "move"
        case .trash: "trash"
        }
    }
}
