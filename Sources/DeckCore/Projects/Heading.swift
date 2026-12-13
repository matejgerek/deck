import Foundation

public struct Heading: Identifiable, Hashable, Sendable, Codable {
    public let id: HeadingID
    public var title: String

    public init(id: HeadingID, title: String) {
        self.id = id
        self.title = title
    }
}
