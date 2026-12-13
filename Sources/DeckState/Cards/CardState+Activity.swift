import DeckCore
import Foundation

extension CardState {
    var activityState: String {
        switch self {
        case .content, .empty: "ok"
        case .degraded: "degraded"
        case .unavailable: "unavailable"
        }
    }
}
