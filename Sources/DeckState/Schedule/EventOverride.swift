import DeckCore
import Foundation

struct EventOverride: Hashable, Sendable {
    var event: CalendarEvent
    var sentAt: Date?

    func isSatisfied(by base: CalendarEvent) -> Bool {
        base.title == event.title && base.start == event.start && base.end == event.end
    }
}
