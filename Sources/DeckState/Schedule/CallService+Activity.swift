import DeckCore
import Foundation

extension CallService {
    var activityName: String {
        switch self {
        case .googleMeet: "meet"
        case .zoom: "zoom"
        case .teams: "teams"
        case .slack: "slack"
        case .webex: "webex"
        }
    }
}
