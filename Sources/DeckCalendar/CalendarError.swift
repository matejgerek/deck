import Foundation

public enum CalendarError: Error, Hashable, Sendable {
    case accessDenied
    case invalidEventID
    case eventNotFound
    case calendarNotFound
    case readOnlyCalendar
    case notOrganizer
    case invalidInterval
    case occurrenceCannotChangeCalendar
    case saveFailed(code: Int)
}

extension CalendarError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .accessDenied: "Deck can't access your calendars"
        case .invalidEventID, .eventNotFound: "This event no longer exists"
        case .calendarNotFound: "This calendar no longer exists"
        case .readOnlyCalendar: "This calendar is read-only"
        case .notOrganizer: "Only the organizer can change this meeting"
        case .invalidInterval: "An event can't end before it starts"
        case .occurrenceCannotChangeCalendar: "A single repeat can't move to another calendar"
        case .saveFailed: "Calendar couldn't save the change"
        }
    }
}
