import Foundation

public struct NoActivity: ActivityRecorder, ActivityReader {
    public init() {}

    public func record(_ event: ActivityEvent) {}

    public func recent(since: Date, about target: ActivityTarget?) async -> [ActivityEvent] { [] }
}
