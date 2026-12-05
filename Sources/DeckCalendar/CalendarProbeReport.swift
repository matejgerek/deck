import DeckCore
import Foundation

struct CalendarProbeReport: Encodable {
    var health: Health
    var calendars: [CalendarInfo]?
    var events: [CalendarEvent]?
    var error: String?
}
