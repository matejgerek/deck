import DeckCore
import Foundation

public struct SuggestionGroup: Identifiable, Hashable, Sendable {
    public var meeting: Meeting
    public var suggestions: [SuggestedTodo]
    public var pending: Int
    public var isExpanded: Bool

    public var id: MeetingID { meeting.id }
}
