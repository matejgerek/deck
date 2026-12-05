import Foundation

public struct SuggestedTodo: Identifiable, Hashable, Sendable, Codable {
    public let id: SuggestionID
    public var title: String
    public var owner: Owner
    public var due: Day?
    public var state: SuggestionState

    public init(id: SuggestionID, title: String, owner: Owner = .me, due: Day? = nil, state: SuggestionState = .pending) {
        self.id = id
        self.title = title
        self.owner = owner
        self.due = due
        self.state = state
    }
}
