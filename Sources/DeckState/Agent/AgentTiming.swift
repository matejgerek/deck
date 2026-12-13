import Foundation

public struct AgentTiming: Hashable, Sendable {
    public var tail: Duration
    public var maxListen: Duration
    public var dwell: Duration
    public var linger: Duration

    public init(
        tail: Duration = .milliseconds(250),
        maxListen: Duration = .seconds(60),
        dwell: Duration = .milliseconds(700),
        linger: Duration = .seconds(6)
    ) {
        self.tail = tail
        self.maxListen = maxListen
        self.dwell = dwell
        self.linger = linger
    }
}
