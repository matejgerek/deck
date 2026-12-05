import DeckCore
import Foundation

struct CalendarProbeReport: Encodable {
    var mode: String
    var authorization: String
    var access: CalendarProbeStep
    var health: Health
    var calendars: CalendarProbeCalendars?
    var today: CalendarProbeStep?
    var todayEvents: CalendarProbeToday?
    var nextSevenDays: CalendarProbeToday?
    var write: CalendarProbeWriteReport?
    var error: String?
}
