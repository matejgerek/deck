import Foundation

public protocol ActivityReader: Sendable {
    func recent(since: Date, about target: ActivityTarget?) async -> [ActivityEvent]
}
