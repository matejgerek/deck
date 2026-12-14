import DeckCore
import Foundation

extension TodoSchedule {
    var activityOption: String {
        switch self {
        case .today: "today"
        case .evening: "evening"
        case .tomorrow: "tomorrow"
        case .date: "date"
        case .anytime: "anytime"
        case .someday: "someday"
        }
    }

    func label(calendar: Calendar = .current) -> String {
        switch self {
        case .today: "Today"
        case .evening: "This Evening"
        case .tomorrow: "Tomorrow"
        case .anytime: "Anytime"
        case .someday: "Someday"
        case let .date(day):
            day.start(in: calendar)?.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)) ?? day.description
        }
    }
}
