import Foundation

public struct FocusLayer: Hashable, Sendable {
    public let name: String

    public init(_ name: String) {
        self.name = name
    }

    public static let board = FocusLayer("board")
    public static let palette = FocusLayer("palette")
}
