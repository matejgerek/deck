import Foundation

public struct ActionTiming: Sendable {
    public var grace: Duration
    public var toast: Duration
    public var fresh: Duration
    public var confirm: Duration

    public init(
        grace: Duration = .milliseconds(1400),
        toast: Duration = .milliseconds(3800),
        fresh: Duration = .milliseconds(1800),
        confirm: Duration = .seconds(10)
    ) {
        self.grace = grace
        self.toast = toast
        self.fresh = fresh
        self.confirm = confirm
    }
}
