import Foundation

public struct Toast: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var text: String
    public var action: ToastAction?

    public init(id: UUID = UUID(), text: String, action: ToastAction? = nil) {
        self.id = id
        self.text = text
        self.action = action
    }
}
