import DeckCore
import Foundation

extension Health {
    var activityState: String {
        switch self {
        case .ok: "ok"
        case .degraded: "degraded"
        case .unavailable: "unavailable"
        }
    }
}
