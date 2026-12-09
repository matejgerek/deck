import Foundation

public struct TextCopier: Sendable {
    private let handler: @MainActor @Sendable (String) -> Void

    public init(_ handler: @escaping @MainActor @Sendable (String) -> Void) {
        self.handler = handler
    }

    @MainActor
    public func copy(_ text: String) {
        handler(text)
    }

    public static let none = TextCopier { _ in
        StateLog.state.notice("Nothing copies text here")
    }
}
