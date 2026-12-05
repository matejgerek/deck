import DeckCore
import Foundation

struct CalendarProbeContent: Encodable {
    var calendars: [CalendarInfo]
    var events: [CalendarEvent]
}
