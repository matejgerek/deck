import DeckCore
import Foundation

extension EventEdit: OptimisticChange {
    func applied(to event: CalendarEvent) -> CalendarEvent {
        var changed = event
        if let title { changed.title = title }
        if let start { changed.start = start }
        if let end { changed.end = end }
        if let calendar { changed.calendar = calendar }
        return changed
    }

    static func isSatisfied(_ event: CalendarEvent, by base: CalendarEvent) -> Bool {
        base.title == event.title && base.start == event.start && base.end == event.end
    }
}
