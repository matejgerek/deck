import Foundation

public enum MeetingOpenVia: String, Hashable, Sendable {
    case column
    case latest
    case palette
    case todoLink = "todo_link"
    case deeplink
    case agent
}
