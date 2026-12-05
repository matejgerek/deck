import Foundation

public struct MeetingSummary: Hashable, Sendable, Codable {
    public var points: [String]

    public init(points: [String]) {
        self.points = points
    }
}
