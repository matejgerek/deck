import Foundation

public struct RecordingTriggerTiming: Sendable {
    public var startWindow: Duration = .seconds(5 * 60)
    public var micLead: Duration = .seconds(5 * 60)
    public var micRelease: Duration = .seconds(10)
    public var quietArming: Duration = .seconds(60)
    public var quietLimit: Duration = .seconds(5 * 60)
    public var countdown: Duration = .seconds(2 * 60)
    public var snooze: Duration = .seconds(15 * 60)
    public var interval: Duration = .seconds(1)
    public var idleInterval: Duration = .seconds(5)

    public init() {}

    public static let standard = RecordingTriggerTiming()
}
