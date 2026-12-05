import Foundation

public enum SuggestionState: Hashable, Sendable, Codable {
    case pending
    case added(TodoID)
    case skipped
}
