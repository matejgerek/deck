import DeckCore
import Foundation

struct CalendarProbeEvent: Encodable {
    var calendar: String
    var isAllDay: Bool
    var minutes: Int
    var hasTitle: Bool
    var hasLocation: Bool
    var attendees: Int
    var organizerIsMe: Bool?
    var myRSVP: String?
    var callService: String?
    var isMeeting: Bool
    var isRecurring: Bool

    init(_ event: CalendarEvent) {
        calendar = event.calendar.rawValue
        isAllDay = event.isAllDay
        minutes = Int(event.interval.duration / 60)
        hasTitle = !event.title.isEmpty
        hasLocation = event.location != nil
        attendees = event.attendees.count
        organizerIsMe = event.organizer?.isMe
        myRSVP = event.myRSVP?.rawValue
        callService = event.callLink?.service.rawValue
        isMeeting = event.isMeeting
        isRecurring = event.isRecurring
    }
}
