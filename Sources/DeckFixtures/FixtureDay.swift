import DeckCore
import Foundation

struct FixtureDay: Sendable {
    var day: Day
    var calendar: Calendar

    init(_ date: Date, calendar: Calendar) {
        self.day = Day(date, calendar: calendar)
        self.calendar = calendar
    }

    func at(_ hour: Int, _ minute: Int, daysFromToday offset: Int = 0) -> Date {
        let target = day.adding(days: offset, calendar: calendar) ?? day
        return TimeOfDay(hour: hour, minute: minute).on(target, calendar: calendar) ?? Date(timeIntervalSince1970: 0)
    }

    func next(_ weekday: String) -> Day? {
        if weekday == "Today" { return day }
        if weekday == "Jan" {
            return Day(year: day.year + 1, month: 1, day: 1)
        }
        let names = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        guard let target = names.firstIndex(of: weekday).map({ $0 + 1 }) else { return nil }
        return (1...7).lazy
            .compactMap { day.adding(days: $0, calendar: calendar) }
            .first { candidate in
                candidate.start(in: calendar).map { calendar.component(.weekday, from: $0) } == target
            }
    }
}
