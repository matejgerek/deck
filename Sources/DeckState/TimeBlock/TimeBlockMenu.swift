import DeckCore
import Foundation

public struct TimeBlockMenu: OptionMenu, Hashable, Sendable {
    public var todo: TodoID
    public var title: String
    public var minutes: Int
    public var calendar: CalendarInfo
    public var slots: [FreeSlot]
    public var selected: Int

    public var options: [FreeSlot] { slots }

    public func fits(_ slot: FreeSlot) -> Bool {
        slot.minutes >= minutes
    }
}
