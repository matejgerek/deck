import DeckCore
import Foundation

@MainActor
struct ItemText {
    let ids: AgentIDs
    let clock: AgentClock

    func todo(_ todo: Todo, showWhen: Bool = false) -> String {
        var parts = ["[\(ids.todo(todo.id))] \(todo.title)"]
        switch todo.status {
        case .completed: parts.append("done")
        case .canceled: parts.append("canceled")
        case .open: if todo.isEvening { parts.append("evening") }
        }
        if showWhen, let when = todo.when, !todo.isEvening { parts.append(whenText(when)) }
        if let deadline = todo.deadline { parts.append("deadline \(clock.relative(deadline))") }
        if let place = place(todo) { parts.append(place) }
        return parts.joined(separator: " · ")
    }

    func whenText(_ when: TodoSchedule) -> String {
        if case let .date(day) = when { return clock.relative(day) }
        return clock.schedule(when).lowercased()
    }

    func place(_ todo: Todo) -> String? {
        if let project = todo.project { return todo.heading.map { "\(project) › \($0)" } ?? project }
        return todo.area
    }

    func event(_ event: CalendarEvent, recorded: Bool, now: Date?) -> String {
        let time = event.isAllDay ? "all day" : clock.range(event.start, event.end)
        var parts = ["[\(ids.event(event.id))] \(time) \(event.title)"]
        if let now, !event.isAllDay, event.start <= now, event.end > now { parts.append("now") }
        if event.isDeclined { parts.append("declined") }
        if let link = event.callLink { parts.append(CallText.name(link.service)) }
        if recorded { parts.append("recorded") }
        return parts.joined(separator: ", ")
    }

    func suggestion(_ suggestion: SuggestedTodo) -> String {
        switch suggestion.owner {
        case .me: suggestion.title
        case let .other(name): "\(name): \(suggestion.title)"
        }
    }

    func meetingWhen(_ meeting: Meeting) -> String {
        let day = clock.day(of: meeting.start)
        return day == clock.today ? clock.time(meeting.start) : "\(clock.relative(day)) \(clock.time(meeting.start))"
    }

    func free(_ start: Date, _ end: Date) -> String {
        "free \(clock.range(start, end))"
    }
}
