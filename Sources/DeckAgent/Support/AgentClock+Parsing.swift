import DeckCore
import Foundation

extension AgentClock {
    func when(_ text: String) -> TodoSchedule? {
        switch Self.words(text) {
        case "today", "now": return .today
        case "evening", "this evening", "tonight": return .evening
        case "tomorrow": return .tomorrow
        case "someday", "later": return .someday
        case "anytime", "out of now", "not now": return .anytime
        default:
            guard let day = day(text) else { return nil }
            if day == today { return .today }
            return day < today ? nil : .date(day)
        }
    }

    func day(_ text: String) -> Day? {
        let words = Self.words(text)
        switch words {
        case "today": return today
        case "tomorrow": return today.adding(days: 1, calendar: calendar)
        case "yesterday": return today.adding(days: -1, calendar: calendar)
        case "next week": return next(weekday: 2)
        default: break
        }
        if let day = Day(isoDate: words) { return day }
        let bare = words.replacingOccurrences(of: "next ", with: "").replacingOccurrences(of: "on ", with: "")
        let fullNames = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
        guard let index = Self.weekdays.indices.first(where: {
            bare == Self.weekdays[$0].lowercased() || bare == fullNames[$0]
        }) else { return nil }
        return next(weekday: index + 1)
    }

    func moment(_ text: String) -> Date? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let date = try? Date(trimmed, strategy: .iso8601) { return date }
        var words = Self.words(trimmed)
        if words.count > 10, Day(isoDate: String(words.prefix(10))) != nil, words.dropFirst(10).first == "t" {
            words = String(words.prefix(10)) + " " + String(words.dropFirst(11))
        }
        words = words.replacingOccurrences(of: " pm", with: "pm").replacingOccurrences(of: " am", with: "am")
        var parts = words.split(separator: " ").map(String.init)
        if parts.count > 1, ["at", "from"].contains(parts[parts.count - 2]) { parts.remove(at: parts.count - 2) }
        guard let last = parts.last, let clock = Self.timeOfDay(last) else { return nil }
        let rest = parts.dropLast().joined(separator: " ")
        let day = rest.isEmpty ? today : self.day(rest)
        return day.flatMap { clock.on($0, calendar: calendar) }
    }

    static func timeOfDay(_ text: String) -> TimeOfDay? {
        var body = text.lowercased().trimmingCharacters(in: .whitespaces)
        var meridiem: String?
        if body.hasSuffix("pm") || body.hasSuffix("am") {
            meridiem = String(body.suffix(2))
            body = String(body.dropLast(2)).trimmingCharacters(in: .whitespaces)
        }
        let pieces = body.split(omittingEmptySubsequences: false, whereSeparator: { $0 == ":" || $0 == "." }).map(String.init)
        guard (1...3).contains(pieces.count),
              pieces.allSatisfy({ !$0.isEmpty && $0.allSatisfy(\.isNumber) }),
              var hour = Int(pieces[0]) else {
            return nil
        }
        let minute = pieces.count > 1 ? Int(pieces[1]) ?? -1 : 0
        let second = pieces.count > 2 ? Int(pieces[2]) ?? -1 : 0
        guard (0..<60).contains(minute), (0..<60).contains(second) else { return nil }
        if let meridiem {
            guard (1...12).contains(hour) else { return nil }
            hour = hour % 12 + (meridiem == "pm" ? 12 : 0)
        }
        guard (0..<24).contains(hour) else { return nil }
        return TimeOfDay(hour: hour, minute: minute)
    }

    private func next(weekday: Int) -> Day? {
        (1...7).lazy
            .compactMap { today.adding(days: $0, calendar: calendar) }
            .first { day in day.start(in: calendar).map { calendar.component(.weekday, from: $0) } == weekday }
    }

    private static func words(_ text: String) -> String {
        text.lowercased().trimmingCharacters(in: .whitespacesAndNewlines).split(separator: " ").joined(separator: " ")
    }
}
