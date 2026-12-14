import DeckCore
import DeckState
import Foundation

@MainActor
struct ScreenText {
    let stores: AgentStores

    private static let todayLimit = 8
    private static let scheduleLimit = 8
    private static let meetingLimit = 4
    private static let movesLimit = 6
    private static let movesWindow: TimeInterval = 600

    private var text: ItemText { ItemText(ids: stores.ids, clock: stores.clock) }
    private var board: AgentBoard { stores.board }

    func build() -> String {
        [nowLine(), focusLine(), todayLine(), scheduleLine(), meetingsLine(), suggestionsLine(), movesLine()]
            .compactMap(\.self)
            .joined(separator: "\n")
    }

    private func nowLine() -> String {
        let now = stores.clock.now()
        let overlay = board.focus.isPresented ? "overlay open" : "overlay hidden"
        let recording = board.recording.isRecording ? "recording on" : "recording off"
        return "Now \(stores.clock.dateTime(now)) · \(overlay) · \(recording)"
    }

    private func focusLine() -> String {
        guard board.focus.isPresented else { return "Focus: nothing, Deck is hidden" }
        if board.panel.isOpen, let detail = board.panel.detail {
            let tab = board.panel.tab == .transcript ? "transcript" : "summary"
            return "Focus: meeting \(detail.meeting.title.quoted()) [\(stores.ids.meeting(detail.meeting.id))] is open, \(tab) tab"
        }
        let layer = board.focus.layer == .board ? "" : " (\(board.focus.layer.name) open)"
        switch board.focus.area {
        case .today: return todayFocus() + layer
        case .schedule: return scheduleFocus() + layer
        case .meetings: return meetingsFocus() + layer
        default: return "Focus: \(board.focus.area.name)" + layer
        }
    }

    private func todayFocus() -> String {
        guard let item = stores.today.selectedItem else { return "Focus: Open work, nothing selected" }
        var notes: [String] = []
        if item.isDone { notes.append("done") }
        if item.todo.isEvening { notes.append("evening") }
        if let deadline = item.todo.deadline { notes.append("deadline \(stores.clock.relative(deadline))") }
        if let place = text.place(item.todo) { notes.append(place) }
        if stores.today.detail?.todo == item.id { notes.append("details open") }
        let suffix = notes.isEmpty ? "" : " (\(notes.joined(separator: ", ")))"
        return "Focus: Open work › \(item.todo.title.quoted()) [\(stores.ids.todo(item.id))]\(suffix)"
    }

    private func scheduleFocus() -> String {
        if let entry = stores.schedule.selectedEntry {
            let event = entry.event
            let time = event.isAllDay ? "all day" : stores.clock.range(event.start, event.end)
            return "Focus: Schedule › \(event.title.quoted()) [\(stores.ids.event(event.id))] \(time)"
        }
        if let gap = stores.schedule.selectedGap { return "Focus: Schedule › \(text.free(gap.start, gap.end))" }
        return "Focus: Schedule, nothing selected"
    }

    private func meetingsFocus() -> String {
        switch stores.meetings.selectedRow {
        case let .group(id)?, let .recent(id)?:
            let title = stores.meetings.meeting(id)?.title ?? "a meeting"
            return "Focus: From meetings › \(title.quoted()) [\(stores.ids.meeting(id))]"
        case let .suggestion(meetingID, suggestionID)?:
            guard let detail = stores.meetings.detail(for: meetingID),
                  let index = detail.suggestions.firstIndex(where: { $0.id == suggestionID }) else { return "Focus: From meetings" }
            let title = text.suggestion(detail.suggestions[index]).quoted()
            let meeting = detail.meeting.title.quoted()
            return "Focus: From meetings › suggested to-do \(title) [\(stores.ids.suggestion(index, of: meetingID))] from \(meeting)"
        case nil:
            return "Focus: From meetings, nothing selected"
        }
    }

    private func todayLine() -> String {
        guard let list = stores.today.currentList else { return "Open work: \(Self.reason(stores.today.list))" }
        let open = list.open.filter { !$0.isDone }
        guard !open.isEmpty else { return "Open work: nothing open" }
        let now = list.now.filter { !$0.isDone }
        let rest = open.filter { !$0.todo.isInToday }
        let line = { (item: TodayItem) in
            "[\(stores.ids.todo(item.id))] \(item.todo.title)" + (item.todo.isEvening ? " (evening)" : "")
        }
        var parts = ["Now \(now.count) of \(TodayStore.nowLimit): " + (now.isEmpty ? "empty" : now.map(line).joined(separator: " · "))]
        var items = rest.prefix(Self.todayLimit).map { item in line(item) + (item.place.map { " (\($0))" } ?? "") }
        if rest.count > Self.todayLimit { items.append("+\(rest.count - Self.todayLimit) below") }
        if !items.isEmpty { parts.append("By project: " + items.joined(separator: " · ")) }
        return "Open work, \(open.count) open. " + parts.joined(separator: ". ")
    }

    private func scheduleLine() -> String {
        guard let agenda = stores.schedule.agenda else { return "Schedule: \(Self.reason(stores.schedule.state))" }
        let now = stores.clock.now()
        let recorded = Set(stores.meetings.digest?.meetings.compactMap(\.event) ?? [])
        var items: [String] = []
        for row in agenda.rows {
            switch row {
            case let .event(entry) where entry.phase != .past:
                items.append(text.event(entry.event, recorded: recorded.contains(entry.id), now: now))
            case let .gap(gap) where gap.end > now:
                items.append(text.free(max(gap.start, now), gap.end))
            default:
                continue
            }
        }
        guard !items.isEmpty else { return "Schedule: nothing left today" }
        let shown = items.prefix(Self.scheduleLimit)
        let more = items.count > shown.count ? " · +\(items.count - shown.count) later" : ""
        return "Schedule: " + shown.joined(separator: " · ") + more
    }

    private func meetingsLine() -> String? {
        guard let digest = stores.meetings.digest else { return "From meetings: \(Self.reason(stores.meetings.state))" }
        let groups = stores.meetings.groups
        let waiting = digest.meetings.filter { meeting in groups.contains { $0.id == meeting.id && $0.pending > 0 } }
        let others = digest.meetings.filter { meeting in !waiting.contains { $0.id == meeting.id } }
        let shown = (waiting + others).prefix(Self.meetingLimit).map { meeting in
            var line = "[\(stores.ids.meeting(meeting.id))] \(meeting.title) \(text.meetingWhen(meeting))"
            if let pending = groups.first(where: { $0.id == meeting.id })?.pending, pending > 0 {
                line += ", " + "suggested to-do".plural(pending) + " waiting"
            }
            return line + Self.state(meeting.state)
        }
        return shown.isEmpty ? nil : "From meetings: " + shown.joined(separator: " · ")
    }

    private func suggestionsLine() -> String? {
        guard board.focus.isPresented else { return nil }
        let meetingID: MeetingID?
        if board.panel.isOpen {
            meetingID = board.panel.detail?.meeting.id
        } else if board.focus.area == .meetings {
            meetingID = stores.meetings.selectedRow?.meeting
        } else {
            meetingID = nil
        }
        guard let meetingID,
              let detail = stores.meetings.detail(for: meetingID) ?? board.panel.detail.flatMap({ $0.meeting.id == meetingID ? $0 : nil })
        else { return nil }
        let pending = detail.suggestions.enumerated().filter { stores.meetings.display($0.element) == .pending }
        guard !pending.isEmpty else { return nil }
        let items = pending.map { index, suggestion in "[\(stores.ids.suggestion(index, of: meetingID))] \(text.suggestion(suggestion))" }
        return "Suggested to-dos from \(detail.meeting.title.quoted()): " + items.joined(separator: " · ")
    }

    private func movesLine() -> String {
        let since = stores.clock.now().addingTimeInterval(-Self.movesWindow)
        let words = MoveText(ids: stores.ids, activity: stores.activity)
        let moves = stores.moves.latest(since: since).compactMap { event in
            words.phrase(event).map { "\(stores.clock.seconds(event.time)) \($0)" }
        }
        guard !moves.isEmpty else { return "Your last moves: none in the last 10 minutes" }
        return "Your last moves: " + moves.suffix(Self.movesLimit).joined(separator: " · ")
    }

    static func reason<Value>(_ state: CardState<Value>) -> String {
        switch state {
        case .content, .degraded: "shown"
        case let .empty(reason): reason.lowercased()
        case let .unavailable(reason, _): "unavailable, \(reason)"
        }
    }

    static func state(_ state: MeetingState) -> String {
        switch state {
        case .ready: ""
        case .recording: ", recording now"
        case .queued, .processing: ", still processing"
        case .failed: ", processing failed"
        }
    }
}
