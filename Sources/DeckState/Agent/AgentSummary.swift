import Foundation

public struct AgentSummary: Hashable, Sendable {
    public var head: String?
    public var text: String
    public var undoable: Bool
    public var note: String?

    public init(head: String?, text: String, undoable: Bool, note: String? = nil) {
        self.head = head
        self.text = text
        self.undoable = undoable
        self.note = note
    }
}
