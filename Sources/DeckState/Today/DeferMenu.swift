import DeckCore
import Foundation

public struct DeferMenu: Hashable, Sendable {
    public var todo: TodoID
    public var title: String
    public var today: Day
    public var selected: Int

    public var options: [DeferOption] { DeferOption.allCases }
}
