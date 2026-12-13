import Foundation

extension Motion {
    public static let agentRing: Double = 1.6
    public static let agentBarRing: Double = 1.8
    public static let agentBreathe: Double = 1.6
    public static let agentShimmer: Double = 1.4
    public static let agentCaret: Double = 1
    public static let agentTick: Double = 0.32
    public static let agentStateChange: Double = 0.2

    public static func wave(at date: Date, period: Double) -> Double {
        let phase = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period) / period
        return 0.5 - 0.5 * cos(phase * 2 * .pi)
    }

    public static func cycle(at date: Date, period: Double) -> Double {
        date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period) / period
    }
}
