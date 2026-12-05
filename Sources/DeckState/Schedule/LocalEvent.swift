import DeckCore
import Foundation

struct LocalEvent: Hashable, Sendable {
    var event: CalendarEvent
    var realID: EventID?
    var createdAt: Date?
    var isUndone = false
}
