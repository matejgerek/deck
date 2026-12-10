import Foundation

public enum FixtureScenario: String, Sendable, CaseIterable {
    case freeNow
    case inMeeting
    case quietDay
    case evening
    case busyDay
    case empty
    case noMeetings
    case unavailable
    case failing

    var clock: (hour: Int, minute: Int) {
        switch self {
        case .inMeeting: (11, 20)
        case .evening: (19, 50)
        default: (10, 52)
        }
    }

    var failure: FixtureFailure {
        switch self {
        case .unavailable: .unavailable
        case .failing: .failing
        default: .none
        }
    }
}
