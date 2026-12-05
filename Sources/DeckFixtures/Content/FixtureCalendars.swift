import DeckCore
import Foundation

enum FixtureCalendars {
    static let work = CalendarID("work")
    static let side = CalendarID("side")
    static let personal = CalendarID("personal")

    static let all: [CalendarInfo] = [
        info(work, "Work", "#6E9BFF"),
        info(side, "Kovac Logistics", "#D49BFF"),
        info(personal, "Personal", "#4CC38A"),
    ]

    private static func info(_ id: CalendarID, _ title: String, _ hex: String) -> CalendarInfo {
        CalendarInfo(
            id: id,
            title: title,
            source: "Fixtures",
            color: CalendarColor(hex: hex) ?? CalendarColor(red: 0.5, green: 0.5, blue: 0.5),
            isWritable: true
        )
    }
}
