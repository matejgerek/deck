import Foundation

public struct FreeGap: Hashable, Sendable {
    public var start: Date
    public var end: Date

    public var minutes: Int { Int(end.timeIntervalSince(start) / 60) }

    static let minimum: TimeInterval = 30 * 60
}
