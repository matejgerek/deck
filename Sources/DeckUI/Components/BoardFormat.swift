import DeckCore
import Foundation

enum BoardFormat {
    static func estimate(_ count: Int) -> String {
        guard count >= 60 else { return "\(count)m" }
        let rest = count % 60
        return rest == 0 ? "\(count / 60)h" : "\(count / 60)h \(rest)m"
    }

    static func day(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    static func range(_ event: CalendarEvent) -> String {
        "\(DeckFormat.time(event.start))–\(DeckFormat.time(event.end))"
    }

    static func deadline(_ deadline: Day, today: Day) -> String {
        if deadline < today { return "Overdue" }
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
