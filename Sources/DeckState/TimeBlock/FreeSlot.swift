import Foundation

public struct FreeSlot: Hashable, Sendable {
    public var start: Date
    public var end: Date

    public var minutes: Int { Int(end.timeIntervalSince(start) / 60) }
}
