import Foundation

enum AgentError: Error, Hashable, Sendable {
    case timedOut
    case unavailable(String)

    var sentence: String {
        switch self {
        case .timedOut: "Deck didn't get an answer in time; try once more, and if it fails again tell the user."
        case .unavailable: "That source isn't available right now; tell the user Deck couldn't read it."
        }
    }
}
