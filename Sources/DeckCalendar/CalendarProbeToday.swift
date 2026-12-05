import DeckCore
import Foundation

struct CalendarProbeToday: Encodable {
    var count: Int
    var allDay: Int
    var meetings: Int
    var declined: Int
    var recurring: Int
    var callLinks: [String: Int]
    var events: [CalendarProbeEvent]

    init(_ events: [CalendarEvent]) {
        count = events.count
        allDay = events.filter(\.isAllDay).count
        meetings = events.filter(\.isMeeting).count
        declined = events.filter { $0.myRSVP == .declined }.count
        recurring = events.filter(\.isRecurring).count
        callLinks = Dictionary(events.compactMap { $0.callLink?.service.rawValue }.map { ($0, 1) }, uniquingKeysWith: +)
        self.events = events.map(CalendarProbeEvent.init)
    }
}
