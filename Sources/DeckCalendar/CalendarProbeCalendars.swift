import DeckCore
import Foundation

struct CalendarProbeCalendars: Encodable {
    var count: Int
    var writable: Int
    var sources: Int
    var fields: [String]
    var items: [CalendarProbeCalendar]

    init(_ calendars: [CalendarInfo]) {
        count = calendars.count
        writable = calendars.filter(\.isWritable).count
        sources = Set(calendars.map(\.source)).count
        fields = ["id", "title", "source", "color", "isWritable"]
        items = calendars.map(CalendarProbeCalendar.init)
    }
}
