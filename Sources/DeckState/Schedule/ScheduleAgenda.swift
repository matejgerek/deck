import DeckCore
import Foundation

public struct ScheduleAgenda: Hashable, Sendable {
    public var entries: [ScheduleEntry]
    public var earlierCount: Int
    public var hasPast: Bool
    public var nowLineBefore: EventID?
    public var showsNowLineAtEnd: Bool
    public var current: ScheduleEntry?
    public var next: ScheduleEntry?
    public var now: Date

    public var hasUpcoming: Bool { entries.contains { $0.phase != .past } }

    public var status: NowStatus {
        if let current {
            let left = Self.minutes(from: now, to: current.event.end)
            let total = Self.minutes(from: current.event.start, to: current.event.end)
            return .inMeeting(current, minutesLeft: left, totalMinutes: total)
        }
        if let next {
            return .free(next: next, minutes: Self.minutes(from: now, to: next.event.start))
        }
        return .clear
    }

    public init(day: ScheduleDay, now: Date, showsEarlier: Bool) {
        let sorted = day.events.sorted { lhs, rhs in
            lhs.isAllDay != rhs.isAllDay ? lhs.isAllDay : (lhs.start, lhs.end) < (rhs.start, rhs.end)
        }
        var all = sorted.map { event in
            ScheduleEntry(event: event, color: day.calendars[event.calendar]?.color, phase: Self.phase(of: event, at: now))
        }
        let nextIndex = all.firstIndex { $0.phase == .upcoming && !$0.isDeclined }
        if let nextIndex {
            all[nextIndex].minutesUntil = Self.minutes(from: now, to: all[nextIndex].event.start)
        }
        let visible = all.filter { showsEarlier || $0.phase != .past }
        self.entries = visible
        self.earlierCount = all.count - visible.count
        self.hasPast = all.contains { $0.phase == .past }
        self.current = all.first { $0.phase == .now && !$0.isDeclined }
        self.next = nextIndex.map { all[$0] }
        self.now = now
        let inEvent = all.contains { $0.phase == .now }
        let firstLater = visible.first { $0.phase == .upcoming }
        self.nowLineBefore = inEvent ? nil : firstLater?.id
        self.showsNowLineAtEnd = !inEvent && firstLater == nil && visible.contains { $0.phase == .past }
    }

    private static func phase(of event: CalendarEvent, at now: Date) -> EventPhase {
        if event.isAllDay { return .allDay }
        if event.end <= now { return .past }
        return event.start <= now ? .now : .upcoming
    }

    static func minutes(from start: Date, to end: Date) -> Int {
        Int((end.timeIntervalSince(start) / 60).rounded(.up))
    }
}
