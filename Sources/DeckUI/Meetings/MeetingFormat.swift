import DeckCore
import Foundation

enum MeetingFormat {
    static func day(_ date: Date, now: Date, calendar: Calendar = .current) -> String {
        if calendar.isDate(date, inSameDayAs: now) { return "Today" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) {
            return "Yesterday"
        }
        return date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    static func when(_ meeting: Meeting, now: Date) -> String {
        let start = "\(day(meeting.start, now: now)) \(DeckFormat.time(meeting.start))"
        guard let duration = meeting.duration else { return start }
        return "\(start) · \(length(duration))"
    }

    static func length(_ duration: Duration) -> String {
        let minutes = max(1, Int(duration.components.seconds) / 60)
        guard minutes >= 60 else { return "\(minutes) min" }
        let rest = minutes % 60
        return rest == 0 ? "\(minutes / 60)h" : "\(minutes / 60)h \(rest)m"
    }

    static func clock(_ duration: Duration) -> String {
        let seconds = max(0, Int(duration.components.seconds))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    static func languages(_ codes: [String]) -> String {
        codes.map { $0.uppercased() }.joined(separator: " · ")
    }

    static func owner(_ owner: Owner) -> String {
        switch owner {
        case .me: "You"
        case let .other(name): name
        }
    }

    static func suggestionMeta(_ suggestion: SuggestedTodo, now: Date) -> String {
        let owner = owner(suggestion.owner)
        guard let due = suggestion.due else { return owner }
        return "\(owner) · due \(DeckFormat.deadline(due, today: Day(now)))"
    }

    static func step(_ step: PipelineStep) -> String {
        switch step {
        case .transcript: "Transcribing and separating speakers"
        case .summary: "Summarising and suggesting to-dos"
        }
    }

    static func panelMeta(_ meeting: Meeting, now: Date) -> String {
        [when(meeting, now: now), meeting.people.joined(separator: ", "), languages(meeting.languages)]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }
}
