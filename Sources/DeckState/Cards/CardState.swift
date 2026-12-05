import DeckCore
import Foundation

public enum CardState<Content: Sendable>: Sendable {
    case content(Content)
    case empty(reason: String)
    case degraded(Content, reason: String)
    case unavailable(reason: String, fix: HealthFix?)
}
