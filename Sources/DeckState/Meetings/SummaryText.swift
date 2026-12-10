import DeckCore
import Foundation

public enum SummaryText {
    public static func markdown(
        _ detail: MeetingDetail,
        accepted: [SuggestedTodo],
        calendar: Calendar = .current
    ) -> String {
        let meeting = detail.meeting
        var lines = ["# \(meeting.title)", "", when(meeting, calendar: calendar)]
        if !meeting.people.isEmpty {
            lines.append("Attendees: \(meeting.people.joined(separator: ", "))")
        }
        if let points = detail.summary?.points, !points.isEmpty {
            lines += ["", "## Summary", ""]
            lines += points.map { "- \($0)" }
        }
        if !accepted.isEmpty {
            lines += ["", "## To-dos", ""]
            lines += accepted.map { "- [ ] \(todo($0, calendar: calendar))" }
        }
        return lines.joined(separator: "\n") + "\n"
    }

    private static func when(_ meeting: Meeting, calendar: Calendar) -> String {
        var style = Date.FormatStyle(date: .abbreviated, time: .shortened)
        style.calendar = calendar
        style.timeZone = calendar.timeZone
        let start = meeting.start.formatted(style)
        guard let duration = meeting.duration else { return start }
        var time = Date.FormatStyle(date: .omitted, time: .shortened)
        time.calendar = calendar
        time.timeZone = calendar.timeZone
        let end = meeting.start.addingTimeInterval(Double(duration.components.seconds))
        return "\(start)–\(end.formatted(time))"
    }

    private static func todo(_ suggestion: SuggestedTodo, calendar: Calendar) -> String {
        var details: [String] = []
        if case let .other(name) = suggestion.owner { details.append(name) }
        if let due = suggestion.due?.start(in: calendar) {
            var style = Date.FormatStyle(date: .abbreviated, time: .omitted)
            style.calendar = calendar
            details.append("due \(due.formatted(style))")
        }
        return details.isEmpty ? suggestion.title : "\(suggestion.title) (\(details.joined(separator: ", ")))"
    }
}
