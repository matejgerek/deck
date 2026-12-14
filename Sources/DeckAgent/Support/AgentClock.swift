import DeckCore
import Foundation

struct AgentClock: Sendable {
    let now: @Sendable () -> Date
    let calendar: Calendar

    static let weekdays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    static let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    var today: Day { Day(now(), calendar: calendar) }

    func day(of date: Date) -> Day {
        Day(date, calendar: calendar)
    }

    func time(_ date: Date) -> String {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
    }

    func seconds(_ date: Date) -> String {
        let parts = calendar.dateComponents([.hour, .minute, .second], from: date)
        return String(format: "%02d:%02d:%02d", parts.hour ?? 0, parts.minute ?? 0, parts.second ?? 0)
    }

    func range(_ start: Date, _ end: Date) -> String {
        "\(time(start))–\(time(end))"
    }

    func text(_ day: Day) -> String {
        guard let start = day.start(in: calendar), (1...12).contains(day.month) else { return day.description }
        let weekday = Self.weekdays[calendar.component(.weekday, from: start) - 1]
        let year = day.year == today.year ? "" : " \(day.year)"
        return "\(weekday) \(day.day) \(Self.months[day.month - 1])\(year)"
    }

    func relative(_ day: Day) -> String {
        let today = today
        if day == today { return "today" }
        if day == today.adding(days: 1, calendar: calendar) { return "tomorrow" }
        if day == today.adding(days: -1, calendar: calendar) { return "yesterday" }
        return text(day)
    }

    func dateTime(_ date: Date) -> String {
        "\(text(day(of: date))) \(time(date))"
    }

    func schedule(_ when: TodoSchedule) -> String {
        switch when {
        case .today: "Today"
        case .evening: "This Evening"
        case .tomorrow: "Tomorrow"
        case .anytime: "Anytime"
        case .someday: "Someday"
        case let .date(day): text(day)
        }
    }

    func interval(of day: Day) -> DateInterval? {
        guard let start = day.start(in: calendar), let end = calendar.date(byAdding: .day, value: 1, to: start) else { return nil }
        return DateInterval(start: start, end: end)
    }

    func at(_ hour: Int, _ minute: Int = 0, on day: Day) -> Date? {
        TimeOfDay(hour: hour, minute: minute).on(day, calendar: calendar)
    }
}
