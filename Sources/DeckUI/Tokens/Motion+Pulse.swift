import Foundation

extension Motion {
    public static let pulsePeriod: Double = 1.4
    public static let pulseFrame: Double = 1.0 / 30

    public static func pulse(at date: Date, low: Double) -> Double {
        let phase = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: pulsePeriod) / pulsePeriod
        return low + (1 - low) * (0.5 + 0.5 * cos(phase * 2 * .pi))
    }
}
