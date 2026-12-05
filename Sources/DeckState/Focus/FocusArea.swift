import Foundation

public struct FocusArea: Hashable, Sendable {
    public let name: String

    public init(_ name: String) {
        self.name = name
    }

    public static let meetings = FocusArea("meetings")
    public static let today = FocusArea("today")
    public static let schedule = FocusArea("schedule")
}
