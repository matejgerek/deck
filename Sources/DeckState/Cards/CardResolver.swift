import DeckCore
import Foundation

enum CardResolver {
    static func resolve<Content: Sendable>(
        health: Health,
        result: Result<Content, any Error>,
        previous: CardState<Content>,
        isEmpty: (Content) -> Bool,
        emptyReason: String
    ) -> CardState<Content> {
        if case let .unavailable(reason, fix) = health {
            return .unavailable(reason: reason, fix: fix)
        }
        switch result {
        case let .success(content):
            if case let .degraded(reason) = health {
                return .degraded(content, reason: reason)
            }
            return isEmpty(content) ? .empty(reason: emptyReason) : .content(content)
        case let .failure(error):
            let reason = error is TimeoutError ? "Took too long to load" : "Couldn't refresh"
            return previous.value.map { .degraded($0, reason: reason) } ?? .unavailable(reason: reason, fix: nil)
        }
    }
}
