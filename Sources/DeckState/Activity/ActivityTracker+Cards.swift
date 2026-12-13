import DeckCore
import Foundation

extension ActivityTracker {
    func noteCard<Content: Sendable>(
        _ name: String,
        provider: String,
        health: Health,
        state: CardState<Content>,
        result: Result<Content, any Error>
    ) {
        noteHealth(provider, scope: "provider", state: health.activityState, reason: nil)
        let reason: String? = switch (health, result) {
        case (.unavailable, _), (.degraded, _): "provider"
        case let (.ok, .failure(error)): error is TimeoutError ? "timeout" : "refresh_failed"
        case (.ok, .success): nil
        }
        noteHealth(name, scope: "card", state: state.activityState, reason: reason)
    }
}
