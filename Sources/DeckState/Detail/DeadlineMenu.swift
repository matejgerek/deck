import DeckCore
import Foundation

public struct DeadlineMenu: OptionMenu, Hashable, Sendable {
    public var todo: TodoID
    public var title: String
    public var today: Day
    public var current: Day?
    public var selected: Int

    public var options: [DeadlineOption] { DeadlineOption.allCases }
}
