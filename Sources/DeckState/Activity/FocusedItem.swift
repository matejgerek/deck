import DeckCore
import Foundation

public struct FocusedItem: Hashable, Sendable {
    public var target: ActivityTarget
    public var title: String?

    public init(_ target: ActivityTarget, title: String? = nil) {
        self.target = target
        self.title = title
    }
}
