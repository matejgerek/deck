import Foundation

public enum TodoMutation: Hashable, Sendable, Codable {
    case complete
    case reopen
    case cancel
    case schedule(TodoSchedule, reminder: TimeOfDay? = nil)
    case edit(TodoEdit)
    case move(TodoPlace)
    case trash
}
