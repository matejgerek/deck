import Foundation

public enum NowStatus: Hashable, Sendable {
    case inMeeting(ScheduleEntry, minutesLeft: Int, totalMinutes: Int)
    case free(next: ScheduleEntry, minutes: Int)
    case clear

    public var progress: Double {
        let fraction: Double = switch self {
        case let .inMeeting(_, left, total): Double(left) / Double(max(1, total))
        case let .free(_, minutes): Double(minutes) / 60
        case .clear: .zero
        }
        return min(1, fraction)
    }
}
