import DeckCore
import Foundation

enum CallText {
    static func name(_ service: CallService) -> String {
        switch service {
        case .googleMeet: "Meet link"
        case .zoom: "Zoom link"
        case .teams: "Teams link"
        case .slack: "Slack huddle"
        case .webex: "Webex link"
        }
    }
}
