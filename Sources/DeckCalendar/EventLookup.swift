import DeckCore
import EventKit
import Foundation

enum EventLookup {
    static func event(_ id: EventID, in store: EKEventStore) throws(CalendarError) -> EKEvent {
        guard let (identifier, occurrence) = EventIdentity.decode(id) else { throw .invalidEventID }
        let direct = store.event(withIdentifier: identifier)
        guard let occurrence else {
            guard let direct else { throw .eventNotFound }
            return direct
        }
        if let direct, matches(direct, identifier: identifier, occurrence: occurrence) {
            return direct
        }
        let day: TimeInterval = 86_400
        // A moved occurrence keeps its original date but is searched by its new one; EventKit caps a search at four years.
        for reach in [day, 730 * day] {
            let predicate = store.predicateForEvents(
                withStart: occurrence.addingTimeInterval(-reach),
                end: occurrence.addingTimeInterval(reach),
                calendars: direct?.calendar.map { [$0] }
            )
            if let found = store.events(matching: predicate).first(where: {
                matches($0, identifier: identifier, occurrence: occurrence)
            }) {
                return found
            }
        }
        throw .eventNotFound
    }

    static func calendar(_ id: CalendarID, in store: EKEventStore) throws(CalendarError) -> EKCalendar {
        guard let calendar = store.calendar(withIdentifier: id.rawValue),
              calendar.allowedEntityTypes.contains(.event) else { throw .calendarNotFound }
        guard calendar.allowsContentModifications else { throw .readOnlyCalendar }
        return calendar
    }

    private static func matches(_ event: EKEvent, identifier: String, occurrence: Date) -> Bool {
        guard event.eventIdentifier == identifier || event.calendarItemIdentifier == identifier else { return false }
        let date = event.occurrenceDate ?? event.startDate
        return Int64(date?.timeIntervalSince1970 ?? 0) == Int64(occurrence.timeIntervalSince1970)
    }
}
