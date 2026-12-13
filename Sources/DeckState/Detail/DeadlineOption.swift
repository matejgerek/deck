import DeckCore
import Foundation

public enum DeadlineOption: CaseIterable, Hashable, Sendable {
    case today
    case tomorrow
    case friday
    case nextMonday
    case none

    public var title: String {
        switch self {
        case .today: "Today"
        case .tomorrow: "Tomorrow"
        case .friday: "This Friday"
        case .nextMonday: "Next Monday"
        case .none: "No deadline"
        }
    }

    var activityOption: String {
        switch self {
        case .today: "today"
        case .tomorrow: "tomorrow"
        case .friday: "friday"
        case .nextMonday: "next_monday"
        case .none: "none"
        }
    }

    public func day(after today: Day, calendar: Calendar = .current) -> Day? {
        switch self {
        case .today: return today
        case .tomorrow: return today.adding(days: 1, calendar: calendar)
        case .friday: return next(weekday: 6, after: today, calendar: calendar, skipWithin: 0)
        case .nextMonday: return next(weekday: 2, after: today, calendar: calendar, skipWithin: 2)
        case .none: return nil
        }
    }

    private func next(weekday: Int, after today: Day, calendar: Calendar, skipWithin days: Int) -> Day? {
        guard let start = today.start(in: calendar) else { return nil }
        let current = calendar.component(.weekday, from: start)
        let ahead = (weekday - current + 7) % 7
        return today.adding(days: ahead < days ? ahead + 7 : ahead, calendar: calendar)
    }
}
