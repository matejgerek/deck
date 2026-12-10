import DeckCore
import Foundation

enum FixtureEvents {
    static func make(_ scenario: FixtureScenario, on day: FixtureDay) -> [CalendarEvent] {
        let all = base(day) + tomorrow(day)
        switch scenario {
        case .quietDay: return all.filter { ["b3", "e6"].contains($0.id.rawValue) }
        case .empty: return []
        default: return all
        }
    }

    private static func base(_ day: FixtureDay) -> [CalendarEvent] {
        let meet = URL(string: "https://meet.google.com/abc-defg-hij").map { CallLink(url: $0, service: .googleMeet) }
        let zoom = URL(string: "https://zoom.us/j/123456789").map { CallLink(url: $0, service: .zoom) }
        return [
            CalendarEvent(
                id: EventID("e1"), title: "Daily standup", start: day.at(9, 0), end: day.at(9, 15),
                calendar: FixtureCalendars.work, attendees: people(["Petra", "Tomáš", "Jana"]),
                callLink: meet, isRecurring: true
            ),
            CalendarEvent(
                id: EventID("e2"), title: "Design sync", start: day.at(11, 0), end: day.at(11, 45),
                calendar: FixtureCalendars.work, attendees: people(["Petra", "Tomáš"]), callLink: meet
            ),
            CalendarEvent(
                id: EventID("e3"), title: "Lunch with Ondrej", start: day.at(12, 30), end: day.at(13, 15),
                calendar: FixtureCalendars.personal, location: "Bistro Lokál"
            ),
            CalendarEvent(
                id: EventID("e4"), title: "Kovac Logistics weekly", start: day.at(14, 0), end: day.at(15, 0),
                calendar: FixtureCalendars.side, attendees: people(["Martin K.", "Eva"]), callLink: zoom, isRecurring: true
            ),
            CalendarEvent(
                id: EventID("e5"), title: "Company all-hands", start: day.at(15, 15), end: day.at(15, 45),
                calendar: FixtureCalendars.work, attendees: people(["Jana", "Ondrej", "Petra"], me: .declined), callLink: meet,
                isEditable: false
            ),
            CalendarEvent(
                id: EventID("b3"), title: "Draft Q1 roadmap", start: day.at(16, 30), end: day.at(17, 30),
                calendar: FixtureCalendars.work
            ),
            CalendarEvent(
                id: EventID("e7"), title: "Coffee with Jana", start: day.at(17, 45), end: day.at(18, 15),
                calendar: FixtureCalendars.personal, location: "Kafe Kontrast", attendees: people(["Jana"], me: .tentative)
            ),
            CalendarEvent(
                id: EventID("e6"), title: "Climbing", start: day.at(18, 30), end: day.at(19, 30),
                calendar: FixtureCalendars.personal, location: "Boulder Bar"
            ),
        ]
    }

    private static func tomorrow(_ day: FixtureDay) -> [CalendarEvent] {
        let meet = URL(string: "https://meet.google.com/abc-defg-hij").map { CallLink(url: $0, service: .googleMeet) }
        return [
            CalendarEvent(
                id: EventID("f1"), title: "Daily standup", start: day.at(9, 0, daysFromToday: 1), end: day.at(9, 15, daysFromToday: 1),
                calendar: FixtureCalendars.work, attendees: people(["Petra", "Tomáš", "Jana"]), callLink: meet, isRecurring: true
            ),
            CalendarEvent(
                id: EventID("f2"), title: "Hub review", start: day.at(10, 0, daysFromToday: 1), end: day.at(11, 0, daysFromToday: 1),
                calendar: FixtureCalendars.work, attendees: people(["Martin K."]), callLink: meet
            ),
            CalendarEvent(
                id: EventID("f3"), title: "Draft investor update", start: day.at(13, 0, daysFromToday: 1),
                end: day.at(14, 30, daysFromToday: 1), calendar: FixtureCalendars.work
            ),
            CalendarEvent(
                id: EventID("f4"), title: "Dentist", start: day.at(16, 0, daysFromToday: 1), end: day.at(17, 0, daysFromToday: 1),
                calendar: FixtureCalendars.personal, location: "Obchodná 12"
            ),
        ]
    }

    private static func people(_ names: [String], me: RSVP = .accepted) -> [Attendee] {
        [Attendee(name: "You", rsvp: me, isMe: true)] + names.map { Attendee(name: $0, rsvp: .accepted) }
    }
}
