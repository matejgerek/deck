import Foundation

public struct RunChanges: Hashable, Sendable {
    public var count: Int
    public var notUndoable: Int

    public init(count: Int = 0, notUndoable: Int = 0) {
        self.count = count
        self.notUndoable = notUndoable
    }

    public var undoable: Int { count - notUndoable }
}
