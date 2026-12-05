import Foundation

public struct LinkOpener: Sendable {
    private let handler: @MainActor @Sendable (URL) -> Void

    public init(_ handler: @escaping @MainActor @Sendable (URL) -> Void) {
        self.handler = handler
    }

    @MainActor
    public func open(_ url: URL) {
        handler(url)
    }

    public static let none = LinkOpener { url in
        BoardLog.state.notice("Nothing opens \(url.scheme ?? "links", privacy: .public) links here")
    }
}
