import Foundation

public enum EventPhase: Hashable, Sendable {
    case allDay
    case past
    case now
    case upcoming
}
