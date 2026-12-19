import DeckCore
import Foundation

extension CalendarEvent {
    func with(id: EventID) -> CalendarEvent {
        CalendarEvent(
            id: id, title: title, start: start, end: end, isAllDay: isAllDay, calendar: calendar, location: location,
            attendees: attendees, organizer: organizer, callLink: callLink, isRecurring: isRecurring,
            isEditable: isEditable, isDeclined: isDeclined
        )
    }
}
