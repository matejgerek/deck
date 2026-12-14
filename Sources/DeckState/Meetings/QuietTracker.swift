import Foundation

public struct QuietTracker: Sendable {
    public private(set) var armedAt: Date?
    private let arming: TimeInterval
    private let limit: TimeInterval
    private var heard: TimeInterval = 0
    private var previous: Date?
    private var wasInConversation = false
    private var lastHeard: Date?

    public init(timing: RecordingTriggerTiming = .standard) {
        arming = timing.quietArming.timeInterval
        limit = timing.quietLimit.timeInterval
    }

    public mutating func observe(inConversation: Bool, at moment: Date) {
        defer {
            previous = moment
            wasInConversation = inConversation
        }
        guard inConversation else { return }
        lastHeard = moment
        guard armedAt == nil else { return }
        if wasInConversation, let previous {
            let step = moment.timeIntervalSince(previous)
            if step > 0 { heard += min(step, 5) }
        }
        if heard >= arming { armedAt = moment }
    }

    public func quiet(at moment: Date) -> TimeInterval {
        guard armedAt != nil, let lastHeard else { return 0 }
        return moment.timeIntervalSince(lastHeard)
    }

    public func isDue(at moment: Date) -> Bool {
        armedAt != nil && quiet(at: moment) >= limit
    }
}
