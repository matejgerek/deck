import DeckCore
import Foundation

extension TodoSchedule {
    var activityOption: String {
        switch self {
        case .today: "today"
        case .evening: "evening"
        case .tomorrow: "tomorrow"
        case .date: "date"
        case .someday: "someday"
        }
    }

    func label(calendar: Calendar = .current) -> String {
        switch self {
        case .today: "Today"
        case .evening: "This Evening"
        case .tomorrow: "Tomorrow"
        case .someday: "Someday"
        case let .date(day):
            day.start(in: calendar)?.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)) ?? day.description
        }
    }
}
