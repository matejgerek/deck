import DeckCore
import Foundation

extension ScheduleStore {
    public var shownAgenda: ScheduleAgenda? {
        guard showsTomorrow else { return agenda }
        return tomorrow.map { ScheduleAgenda(day: $0, now: now, showsEarlier: true, isToday: false) }
    }

    public var selectedRowID: ScheduleRowID? {
        guard let rows = shownAgenda?.rows, !rows.isEmpty else { return nil }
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
        guard case .gap? = selectedRowID else { return nil }
        for case let .gap(gap) in shownAgenda?.rows ?? [] where ScheduleRow.gap(gap).id == selectedRowID {
            return gap
        }
        return nil
    }

    public var selectedEntry: ScheduleEntry? {
        guard let id = selection else { return nil }
        return shownAgenda?.entries.first { $0.id == id }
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

    func loadTomorrow(after start: Date) async {
        let provider = provider
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        let interval = DateInterval(start: start, end: end)
        let moment = now
        tomorrow = try? await Deadline.run(within: timeout) {
            async let events = provider.events(in: interval)
            async let calendars = provider.calendars()
            let infos = try await calendars
            let byID = Dictionary(infos.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            return ScheduleDay(events: try await events, calendars: byID, now: moment, calendarOrder: infos.map(\.id))
        }
    }
}
