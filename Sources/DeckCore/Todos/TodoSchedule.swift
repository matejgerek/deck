import Foundation

public enum TodoSchedule: Hashable, Sendable, Codable {
    case today
    case evening
    case tomorrow
    case date(Day)
    case anytime
    case someday
}
