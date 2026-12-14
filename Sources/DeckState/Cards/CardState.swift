import DeckCore
import Foundation

public enum CardState<Content: Sendable>: Sendable {
    case content(Content)
    case empty(reason: String)
    case degraded(Content, reason: String)
    case unavailable(reason: String, fix: HealthFix?)

    public var value: Content? {
        switch self {
        case let .content(value), let .degraded(value, _): value
        case .empty, .unavailable: nil
        }
    }
}
