import DeckCore
import Foundation

public enum MeetingsColumnRow: Hashable, Sendable {
    case group(MeetingID)
    case suggestion(MeetingID, SuggestionID)
    case recent(MeetingID)

    public var meeting: MeetingID {
        switch self {
        case let .group(meeting), let .suggestion(meeting, _), let .recent(meeting): meeting
        }
    }
}
