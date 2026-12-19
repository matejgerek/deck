import DeckCore
import Foundation

enum DeckFormat {
    static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour().minute())
    }

    static var timeColumn: CGFloat {
        switch Locale.current.hourCycle {
        case .oneToTwelve, .zeroToEleven: Metrics.twelveHourTimeColumn
        default: Metrics.timeColumn
        }
    }

    static func length(from start: Date, to end: Date) -> String {
        length(minutes: Int(end.timeIntervalSince(start) / 60))
    }

    static func length(minutes: Int) -> String {
        guard minutes >= 60 else { return "\(minutes) min" }
        let rest = minutes % 60
        return rest == 0 ? "\(minutes / 60)h" : "\(minutes / 60)h \(rest)m"
    }

    static func deadline(_ deadline: Day, today: Day, calendar: Calendar = .current) -> String {
        if deadline <= today { return deadline == today ? "Today" : "Overdue" }
        guard let date = deadline.start(in: calendar) else { return deadline.description }
        if let week = today.adding(days: 7, calendar: calendar), deadline < week {
            return date.formatted(.dateTime.weekday(.abbreviated))
        }
        return date.formatted(.dateTime.day().month(.abbreviated))
    }
}
