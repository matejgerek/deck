import DeckCore
import EventKit
import Foundation

enum EventEditing {
    static func ensureEditable(_ event: EKEvent) throws(CalendarError) {
        guard event.calendar?.allowsContentModifications == true else { throw .readOnlyCalendar }
        if event.hasAttendees, let organizer = event.organizer, !organizer.isCurrentUser {
            throw .notOrganizer
        }
    }

    static func apply(_ edit: EventEdit, to event: EKEvent, span: EditSpan, in store: EKEventStore) throws(CalendarError) {
        if let title = edit.title {
            event.title = title
        }
        if edit.start != nil || edit.end != nil {
            let start = edit.start ?? event.startDate ?? Date()
            let duration = (event.endDate ?? start).timeIntervalSince(event.startDate ?? start)
            let end = edit.end ?? start.addingTimeInterval(duration)
            guard end >= start else { throw .invalidInterval }
            event.startDate = start
            event.endDate = end
        }
        if let target = edit.calendar, target.rawValue != event.calendar?.calendarIdentifier {
            if span == .thisEvent, EventKitMapping.isRecurring(event) { throw .occurrenceCannotChangeCalendar }
            event.calendar = try EventLookup.calendar(target, in: store)
        }
    }

    static func save(_ event: EKEvent, span: EditSpan, in store: EKEventStore) throws(CalendarError) {
        do {
            try store.save(event, span: span.eventKit, commit: true)
        } catch {
            store.reset()
            throw failure(error)
        }
    }

    static func remove(_ event: EKEvent, span: EditSpan, in store: EKEventStore) throws(CalendarError) {
        do {
            try store.remove(event, span: span.eventKit, commit: true)
        } catch {
            store.reset()
            throw failure(error)
        }
    }

    private static func failure(_ error: any Error) -> CalendarError {
        guard let error = error as? EKError else { return .saveFailed(code: (error as NSError).code) }
        switch error.code {
        case .datesInverted, .durationGreaterThanRecurrence, .startDateCollidesWithOtherOccurrence: return .invalidInterval
        case .calendarReadOnly, .eventNotMutable, .calendarIsImmutable, .calendarDoesNotAllowEvents: return .readOnlyCalendar
        case .invitesCannotBeMoved: return .notOrganizer
        case .eventStoreNotAuthorized: return .accessDenied
        default: return .saveFailed(code: error.code.rawValue)
        }
    }
}

private extension EditSpan {
    var eventKit: EKSpan {
        switch self {
        case .thisEvent: .thisEvent
        case .futureEvents: .futureEvents
        }
    }
}
