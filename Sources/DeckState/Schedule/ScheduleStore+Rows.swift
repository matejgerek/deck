import DeckCore
import Foundation

extension ScheduleStore {
    public var shownAgenda: ScheduleAgenda? {
        guard showsTomorrow else { return agenda }
        return tomorrow.map { ScheduleAgenda(day: shown($0), now: now, showsEarlier: true, isToday: false) }
    }

    public var selectedRowID: ScheduleRowID? {
        selectedRowID(in: shownAgenda)
    }

    public func selectedRowID(in agenda: ScheduleAgenda?) -> ScheduleRowID? {
        guard let rows = agenda?.rows, !rows.isEmpty else { return nil }
        if let selectedRow, rows.contains(where: { $0.id == selectedRow }) { return selectedRow }
        let firstLater = rows.first { row in
            if case let .event(entry) = row { return entry.phase != .past }
            return true
        }
        return (firstLater ?? rows.first)?.id
    }

    public var selection: EventID? {
        guard case let .event(id)? = selectedRowID else { return nil }
        return id
    }

    public var selectedGap: FreeGap? {
        let agenda = shownAgenda
        guard case let .gap(end)? = selectedRowID(in: agenda) else { return nil }
        for case let .gap(gap) in agenda?.rows ?? [] where gap.end == end {
            return gap
        }
        return nil
    }

    public var selectedEntry: ScheduleEntry? {
        let agenda = shownAgenda
        guard case let .event(id)? = selectedRowID(in: agenda) else { return nil }
        return agenda?.entries.first { $0.id == id }
    }

    public var focusedBlockTitle: String? {
        guard isFocused, !showsTomorrow, let event = selectedEntry?.event, !event.isAllDay, !event.isDeclined else { return nil }
        return event.title
    }

    public var joinTarget: ScheduleEntry? {
        guard let day = shownDay else { return nil }
        let entries = ScheduleAgenda(day: day, now: now, showsEarlier: true).entries.filter { entry in
            entry.event.isMeeting && !entry.isDeclined && !entry.event.isAllDay && entry.phase != .past
        }
        return entries.first { $0.phase == .now } ?? entries.first
    }

    public func toggleDay() {
        showsTomorrow.toggle()
        selectedRow = nil
    }

    func showToday() {
        guard showsTomorrow else { return }
        showsTomorrow = false
        selectedRow = nil
    }

    func dayInterval(from start: Date) -> DateInterval {
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        return DateInterval(start: start, end: end)
    }

    func loadTomorrow(_ interval: DateInterval, calendars today: ScheduleDay, now moment: Date) async {
        let provider = provider
        let events = try? await Deadline.run(within: timeout) { try await provider.events(in: interval) }
        tomorrow = events.map { ScheduleDay(events: $0, calendars: today.calendars, now: moment, calendarOrder: today.calendarOrder) }
    }
}
