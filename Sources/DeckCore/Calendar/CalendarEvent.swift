import Foundation

public struct CalendarEvent: Identifiable, Hashable, Sendable, Codable {
    public let id: EventID
    public var title: String
    public var start: Date
    public var end: Date
    public var isAllDay: Bool
    public var calendar: CalendarID
    public var location: String?
    public var attendees: [Attendee]
    public var organizer: Attendee?
    public var callLink: CallLink?
    public var isRecurring: Bool
    public var isEditable: Bool
    public var isDeclined: Bool

    public init(
        id: EventID,
        title: String,
        start: Date,
        end: Date,
        isAllDay: Bool = false,
        calendar: CalendarID,
        location: String? = nil,
        attendees: [Attendee] = [],
        organizer: Attendee? = nil,
        callLink: CallLink? = nil,
        isRecurring: Bool = false,
        isEditable: Bool = true,
        isDeclined: Bool? = nil
    ) {
        self.id = id
        self.title = title
        self.start = start
        self.end = end
        self.isAllDay = isAllDay
        self.calendar = calendar
        self.location = location
        self.attendees = attendees
        self.organizer = organizer
        self.callLink = callLink
        self.isRecurring = isRecurring
        self.isEditable = isEditable
        self.isDeclined = isDeclined ?? (attendees.first { $0.isMe }?.rsvp == .declined)
    }

    public var myRSVP: RSVP? { attendees.first { $0.isMe }?.rsvp }

    public var isMeeting: Bool { callLink != nil || attendees.contains { !$0.isMe } }

    public var interval: DateInterval { DateInterval(start: start, end: max(start, end)) }
}
