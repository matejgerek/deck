import DeckCore
import Foundation

enum FreeSlots {
    static func find(
        in events: [CalendarEvent],
        from now: Date,
        until end: Date,
        step: Int = 15,
        limit: Int = 9,
        calendar: Calendar = .current
    ) -> [FreeSlot] {
        let busy = events
            .filter { !$0.isAllDay && !$0.isDeclined && $0.end > now && $0.start < end }
            .map(\.interval)
            .sorted { $0.start < $1.start }
        var cursor = roundUp(now, to: step, calendar: calendar)
        var slots: [FreeSlot] = []
        for interval in busy {
            if interval.start > cursor {
                slots.append(FreeSlot(start: cursor, end: min(interval.start, end)))
            }
            cursor = max(cursor, interval.end)
        }
        if cursor < end {
            slots.append(FreeSlot(start: cursor, end: end))
        }
        return Array(slots.filter { $0.minutes >= step }.prefix(limit))
    }

    private static func roundUp(_ date: Date, to step: Int, calendar: Calendar) -> Date {
        let midnight = calendar.startOfDay(for: date)
        let span = TimeInterval(step * 60)
        return midnight.addingTimeInterval((date.timeIntervalSince(midnight) / span).rounded(.up) * span)
    }
}
