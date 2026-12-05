import DeckCore
import Foundation

enum DeepLink: Hashable {
    case show
    case settings
    case meeting(MeetingID)

    init?(url: URL) {
        guard url.scheme?.lowercased() == "deck", let host = url.host()?.lowercased() else { return nil }
        switch host {
        case "show": self = .show
        case "settings": self = .settings
        case "meeting":
            guard let id = url.pathComponents.dropFirst().first, !id.isEmpty else { return nil }
            self = .meeting(MeetingID(id))
        default: return nil
        }
    }
}
