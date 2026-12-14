import DeckCore
import Foundation

enum DetailFormat {
    static func place(_ todo: Todo) -> String? {
        let parts = [todo.area, todo.project, todo.heading].compactMap { $0 }.filter { !$0.isEmpty }
        if todo.kind == .project {
            return (["Project"] + parts).joined(separator: " · ")
        }
        return parts.isEmpty ? nil : parts.joined(separator: " › ")
    }

    static func when(_ todo: Todo, isDone: Bool) -> String {
        if isDone { return todo.status == .canceled ? "Canceled" : "Done" }
        var parts = [todo.isEvening ? "Now, this evening" : todo.isInToday ? "Now" : "Anytime"]
        if let reminder = todo.reminder { parts.append("reminder \(DeckFormat.time(reminder))") }
        if todo.repeats { parts.append("repeats") }
        return parts.joined(separator: " · ")
    }

    static func deadline(_ deadline: Day, today: Day, calendar: Calendar = .current) -> String {
        if deadline == today { return "Today" }
        guard let date = deadline.start(in: calendar), let start = today.start(in: calendar) else { return deadline.description }
        let days = calendar.dateComponents([.day], from: start, to: date).day ?? 0
        let name = date.formatted(.dateTime.weekday(.wide).day().month(.abbreviated))
        switch days {
        case 1: return "Tomorrow · \(name)"
        case -1: return "\(name) · yesterday"
        case ..<0: return "\(name) · \(-days) days ago"
        default: return "\(name) · in \(days) days"
        }
    }

    static func stamp(_ todo: Todo, now: Date, calendar: Calendar = .current) -> String {
        if todo.repeats { return "Repeating · its schedule changes only in the to-do app" }
        var parts: [String] = []
        if let created = todo.created { parts.append("Created \(relative(created, now: now, calendar: calendar))") }
        if let modified = todo.modified, let created = todo.created,
           !calendar.isDate(modified, inSameDayAs: created) {
            parts.append("edited \(relative(modified, now: now, calendar: calendar))")
        }
        return parts.joined(separator: " · ")
    }

    private static func relative(_ date: Date, now: Date, calendar: Calendar) -> String {
        if calendar.isDate(date, inSameDayAs: now) { return "today" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) {
            return "yesterday"
        }
        let sameYear = calendar.component(.year, from: date) == calendar.component(.year, from: now)
        return sameYear
            ? date.formatted(.dateTime.day().month(.abbreviated))
            : date.formatted(.dateTime.day().month(.abbreviated).year())
    }
}
