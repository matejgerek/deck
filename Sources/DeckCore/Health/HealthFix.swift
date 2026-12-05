import Foundation

public struct HealthFix: Hashable, Sendable, Codable {
    public var title: String
    public var url: URL?

    public init(title: String, url: URL? = nil) {
        self.title = title
        self.url = url
    }

    public static func inSettings(_ title: String) -> HealthFix {
        HealthFix(title: title, url: URL(string: "deck://settings"))
    }
}
