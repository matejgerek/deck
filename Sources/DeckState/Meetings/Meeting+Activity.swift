import DeckCore
import Foundation

extension Meeting {
    func minutesSinceEnd(at now: Date) -> Int? {
        guard let duration else { return nil }
        let end = start.addingTimeInterval(duration.timeInterval)
        return max(0, Int(now.timeIntervalSince(end) / 60))
    }
}
