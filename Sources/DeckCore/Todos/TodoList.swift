import Foundation

public enum TodoList: String, Hashable, Sendable, Codable, CaseIterable {
    case inbox
    case today
    case upcoming
    case anytime
    case someday
    case logbook
}
