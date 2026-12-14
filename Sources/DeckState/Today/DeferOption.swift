import DeckCore
import Foundation

public enum DeferOption: CaseIterable, Hashable, Sendable {
    case now
    case anytime
    case tomorrow
    case evening
    case nextWeek
    case someday

    public var title: String {
        switch self {
        case .now: "Now"
        case .anytime: "Anytime"
        case .tomorrow: "Tomorrow"
        case .evening: "This Evening"
        case .nextWeek: "Next week"
        case .someday: "Someday"
        }
    }

    public static func options(inNow: Bool) -> [DeferOption] {
        inNow ? [.anytime, .evening, .tomorrow, .nextWeek, .someday] : [.now, .tomorrow, .nextWeek, .someday]
    }

    public var note: String? {
        switch self {
        case .tomorrow, .nextWeek: nil
        case .now: "Things Today"
        case .anytime: "Out of Now, stays under its project"
        case .evening: "Stays in Now, after work"
        case .someday: "Out of sight until you pick it again"
        }
    }

    public func day(after today: Day, calendar: Calendar = .current) -> Day? {
        switch self {
        case .tomorrow:
            return today.adding(days: 1, calendar: calendar)
        case .nextWeek:
            guard let start = today.start(in: calendar) else { return nil }
            let weekday = calendar.component(.weekday, from: start)
            let ahead = (9 - weekday) % 7
            return today.adding(days: ahead == 0 ? 7 : ahead, calendar: calendar)
        case .now, .anytime, .evening, .someday:
            return nil
        }
    }

    var activityOption: String {
        switch self {
        case .now: "now"
        case .anytime: "anytime"
        case .tomorrow: "tomorrow"
        case .evening: "evening"
        case .nextWeek: "next_week"
        case .someday: "someday"
        }
    }

    func schedule(after today: Day) -> TodoSchedule {
        switch self {
        case .now: .today
        case .anytime: .anytime
        case .tomorrow: .tomorrow
        case .evening: .evening
        case .nextWeek: day(after: today).map(TodoSchedule.date) ?? .tomorrow
        case .someday: .someday
        }
    }
}
