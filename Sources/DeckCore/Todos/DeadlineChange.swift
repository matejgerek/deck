import Foundation

public enum DeadlineChange: Hashable, Sendable, Codable {
    case set(Day)
    case clear
}
