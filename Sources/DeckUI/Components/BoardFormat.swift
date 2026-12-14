import DeckCore
import DeckState
import Foundation

enum BoardFormat {
    static func estimate(_ count: Int) -> String {
        guard count >= 60 else { return "\(count)m" }
        let rest = count % 60
        return rest == 0 ? "\(count / 60)h" : "\(count / 60)h \(rest)m"
    }

    static func since(_ day: Day, today: Day, calendar: Calendar = .current) -> String {
        guard let date = day.start(in: calendar) else { return day.description }
        if let week = day.adding(days: 7, calendar: calendar), week > today {
            return date.formatted(.dateTime.weekday(.abbreviated))
        }
        return date.formatted(.dateTime.day().month(.abbreviated))
    }

    static func meeting(_ reference: MeetingReference, today: Day, calendar: Calendar = .current) -> String {
        let title = reference.title.map { "From \($0)" } ?? "From a meeting"
        let raw = reference.id.rawValue
        guard raw.count >= 17, let day = Day(isoDate: String(raw.prefix(10))) else { return title }
        if day == today {
            let clock = raw.dropFirst(11).prefix(4)
            guard clock.count == 4, clock.allSatisfy(\.isNumber) else { return title }
            return "\(title), \(clock.prefix(2)):\(clock.suffix(2))"
        }
        return "\(title), \(since(day, today: today, calendar: calendar))"
    }

    static func day(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    static func range(_ event: CalendarEvent) -> String {
        "\(DeckFormat.time(event.start))–\(DeckFormat.time(event.end))"
    }

    static func deadline(_ deadline: Day, today: Day, calendar: Calendar = .current) -> String {
        if deadline < today {
            let from = deadline.start(in: calendar), to = today.start(in: calendar)
            let days = from.flatMap { start in to.flatMap { calendar.dateComponents([.day], from: start, to: $0).day } } ?? 1
            return days == 1 ? "1 day late" : "\(days) days late"
        }
        if deadline == today { return "Due today" }
        return "Due \(DeckFormat.deadline(deadline, today: today))"
    }

    static func service(_ service: CallService) -> String {
        switch service {
        case .googleMeet: "Google Meet"
        case .zoom: "Zoom"
        case .teams: "Teams"
        case .slack: "Slack huddle"
        case .webex: "Webex"
        }
    }

    static func ringValue(_ status: NowStatusValue) -> (number: String, unit: String) {
        switch status {
        case let .minutesLeft(count): ("\(count)", "min")
        case let .minutesFree(count) where count < 100: ("\(count)", "min")
        case let .minutesFree(count):
            (String(format: "%g", (Double(count) / 6).rounded() / 10), "h")
        case .restOfDay: ("–", "free")
        }
    }
}
