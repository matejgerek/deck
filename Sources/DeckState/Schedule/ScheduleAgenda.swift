import DeckCore
import Foundation

public struct ScheduleAgenda: Hashable, Sendable {
    public var entries: [ScheduleEntry]
    public var rows: [ScheduleRow]
    public var earlierCount: Int
    public var hasPast: Bool
    public var nowLineBefore: ScheduleRowID?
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

    public init(day: ScheduleDay, now: Date, showsEarlier: Bool, isToday: Bool = true) {
        let sorted = day.events.sorted { lhs, rhs in
            lhs.isAllDay != rhs.isAllDay ? lhs.isAllDay : (lhs.start, lhs.end) < (rhs.start, rhs.end)
        }
        var all = sorted.map { event in
            ScheduleEntry(
                event: event,
                color: day.calendars[event.calendar]?.color,
                phase: isToday ? Self.phase(of: event, at: now) : (event.isAllDay ? .allDay : .upcoming)
            )
        }
        let nextIndex = isToday ? all.firstIndex { $0.phase == .upcoming && !$0.isDeclined } : nil
        if let nextIndex {
            all[nextIndex].minutesUntil = Self.minutes(from: now, to: all[nextIndex].event.start)
        }
        let isVisible: (ScheduleEntry) -> Bool = { showsEarlier || $0.phase != .past }
        let visible = all.filter(isVisible)
        let rows = Self.rows(all, isVisible: isVisible, from: isToday ? now : nil)
        self.entries = visible
        self.rows = rows
        self.earlierCount = all.count - visible.count
        self.hasPast = all.contains { $0.phase == .past }
        self.current = all.first { $0.phase == .now && !$0.isDeclined }
        self.next = nextIndex.map { all[$0] }
        self.now = now
        let inEvent = all.contains { $0.phase == .now && !$0.isDeclined }
        let firstLater = visible.first { $0.phase == .upcoming }
        let laterIndex = firstLater.flatMap { later in rows.firstIndex { $0.id == .event(later.id) } }
        if isToday, !inEvent, let laterIndex {
            let before = laterIndex > 0 ? rows[laterIndex - 1] : nil
            if case .gap? = before, let before { self.nowLineBefore = before.id } else { self.nowLineBefore = rows[laterIndex].id }
        } else {
            self.nowLineBefore = nil
        }
        self.showsNowLineAtEnd = isToday && !inEvent && firstLater == nil && visible.contains { $0.phase == .past }
    }

    private static func rows(_ entries: [ScheduleEntry], isVisible: (ScheduleEntry) -> Bool, from now: Date?) -> [ScheduleRow] {
        var gaps: [FreeGap] = []
        var busyUntil: Date?
        for entry in entries where !entry.event.isAllDay && !entry.isDeclined {
            let event = entry.event
            if let busy = busyUntil {
                let start = max(busy, now ?? busy)
                if event.start.timeIntervalSince(start) >= FreeGap.minimum {
                    gaps.append(FreeGap(start: start, end: event.start))
                }
            }
            busyUntil = max(busyUntil ?? event.end, event.end)
        }
        var rows: [ScheduleRow] = []
        rows.reserveCapacity(entries.count + gaps.count)
        var gapIndex = 0
        for entry in entries where isVisible(entry) {
            while gapIndex < gaps.count, !entry.event.isAllDay,
                  (!entry.isDeclined && gaps[gapIndex].start <= entry.event.start) || gaps[gapIndex].end <= entry.event.start {
                rows.append(.gap(gaps[gapIndex]))
                gapIndex += 1
            }
            rows.append(.event(entry))
        }
        while gapIndex < gaps.count {
            rows.append(.gap(gaps[gapIndex]))
            gapIndex += 1
        }
        return rows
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
