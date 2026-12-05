import Foundation

struct AudioEntry: Hashable, Sendable {
    var url: URL
    var channels: [AudioRole]
    var start: Double
    var duration: Double
    var fingerprint: String

    var end: Double { start + duration }

    func overlaps(_ start: Double, _ end: Double) -> Bool {
        self.start < end && self.end > start
    }

    func weight(of channel: Int, gains: [AudioRole: Float]) -> Float {
        guard channel < channels.count else { return 0 }
        let role = channels[channel]
        if role == .mixed {
            return (gains[.mixed] ?? 1) / Float(channels.filter { $0 == .mixed }.count)
        }
        return gains[role] ?? 1
    }
}
