import DeckCore
import Foundation

public struct DeferMenu: OptionMenu, Hashable, Sendable {
    public var todo: TodoID
    public var title: String
    public var today: Day
    public var selected: Int
    public var inNow = false

    public var options: [DeferOption] { DeferOption.options(inNow: inNow) }
}
