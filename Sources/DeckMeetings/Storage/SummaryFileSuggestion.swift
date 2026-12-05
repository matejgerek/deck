import DeckCore
import Foundation

struct SummaryFileSuggestion: Codable, Hashable, Sendable {
    var id: SuggestionID
    var title: String
    var ownerIsMe: Bool
    var ownerName: String?
    var due: Day?
    var state: SuggestionState

    var suggestion: SuggestedTodo {
        SuggestedTodo(id: id, title: title, owner: owner, due: due, state: state)
    }

    var owner: Owner {
        if ownerIsMe { return .me }
        return .other(ownerName ?? "")
    }
}
