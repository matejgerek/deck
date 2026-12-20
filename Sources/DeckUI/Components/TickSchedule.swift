import SwiftUI

struct TickSchedule: TimelineSchedule {
    var interval: Double
    var paused: Bool

    func entries(from startDate: Date, mode: TimelineScheduleMode) -> some Sequence<Date> {
        sequence(first: startDate) { paused ? nil : $0.addingTimeInterval(interval) }
    }
}
