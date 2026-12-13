import DeckCore
import DeckState
import Foundation

@MainActor
struct MeetingText {
    let ids: AgentIDs
    let clock: AgentClock
    let detail: MeetingDetail

    private static let page = 80
    private static let before = 2
    private static let after = 1
    private static let matchLimit = 20

    private var meeting: Meeting { detail.meeting }
    private var lines: [TranscriptLine] { detail.transcript?.lines ?? [] }

    func header() -> String {
        var parts = ["\(meeting.title) [\(ids.meeting(meeting.id))]", clock.dateTime(meeting.start)]
        if let duration = meeting.duration { parts.append("\(Int(duration / .seconds(60))) min") }
        let people = meeting.people.filter { $0 != "You" }
        if !people.isEmpty { parts.append("with " + people.joined(separator: ", ")) }
        return parts.joined(separator: " · ") + ScreenText.state(meeting.state)
    }

    func summary() -> String {
        guard let points = detail.summary?.points, !points.isEmpty else { return "Summary: none yet." }
        return (["Summary:"] + points.map { "- " + $0 }).joined(separator: "\n")
    }

    func suggestions(display: (SuggestedTodo) -> SuggestionDisplay) -> String {
        guard !detail.suggestions.isEmpty else { return "Suggested to-dos: none." }
        let text = ItemText(ids: ids, clock: clock)
        let items = detail.suggestions.enumerated().map { index, suggestion in
            var parts = ["[\(ids.suggestion(index, of: meeting.id))] \(text.suggestion(suggestion))"]
            if let due = suggestion.due { parts.append("due \(clock.relative(due))") }
            let state = switch display(suggestion) {
            case .pending: "waiting"
            case .added: "added"
            case .skipped: "skipped"
            }
            parts.append(state)
            return parts.joined(separator: " · ")
        }
        return (["Suggested to-dos:"] + items).joined(separator: "\n")
    }

    func speakers() -> String {
        var counts: [String: Int] = [:]
        var order: [String] = []
        for line in lines {
            if counts[line.speaker.name] == nil { order.append(line.speaker.name) }
            counts[line.speaker.name, default: 0] += 1
        }
        guard !order.isEmpty else { return "Speakers: no transcript." }
        return "Speakers: " + order.map { "\($0) (\("line".plural(counts[$0] ?? 0)))" }.joined(separator: ", ")
    }

    func transcript(search: String?, speaker: String?, from: Int?) -> String {
        guard !lines.isEmpty else { return "Transcript: none yet." }
        let query = search?.trimmed ?? ""
        guard !query.isEmpty || speaker != nil else { return page(from: from ?? 1) }
        let matches = lines.indices.filter { index in
            (speaker.map { Self.isSpeaker(lines[index].speaker, $0) } ?? true) && (query.isEmpty || Self.contains(lines[index].text, query))
        }
        let what = [query.isEmpty ? nil : query.quoted(), speaker.map { "by \($0)" }].compactMap(\.self).joined(separator: " ")
        guard !matches.isEmpty else {
            return "Transcript: no lines \(what). Try other words, or read it page by page with from_line."
        }
        var shown: [Int] = []
        for index in matches.prefix(Self.matchLimit) {
            for line in max(0, index - Self.before)...min(lines.count - 1, index + Self.after) where !shown.contains(line) {
                shown.append(line)
            }
        }
        var output = ["Transcript, \("match".plural(matches.count)) \(what):"]
        for (position, index) in shown.enumerated() {
            if position > 0, shown[position - 1] != index - 1 { output.append("…") }
            output.append(line(index))
        }
        if matches.count > Self.matchLimit { output.append("+\(matches.count - Self.matchLimit) more matches; narrow the search") }
        return output.joined(separator: "\n")
    }

    private func page(from first: Int) -> String {
        let start = max(1, first)
        guard start <= lines.count else { return "Transcript has \("line".plural(lines.count)); from_line \(start) is past the end." }
        let end = min(lines.count, start + Self.page - 1)
        let more = end < lines.count ? " (call again with from_line \(end + 1) for more)" : ""
        let output = ["Transcript lines \(start)–\(end) of \(lines.count)\(more):"] + (start...end).map { line($0 - 1) }
        return output.joined(separator: "\n")
    }

    private func line(_ index: Int) -> String {
        "L\(index + 1) \(lines[index].speaker.name): \(lines[index].text)"
    }

    private static func isSpeaker(_ speaker: Speaker, _ wanted: String) -> Bool {
        let name = wanted.trimmed.lowercased()
        if ["me", "i", "you", "myself"].contains(name) { return speaker.isMe }
        return speaker.name.range(of: wanted.trimmed, options: [.caseInsensitive, .diacriticInsensitive]) != nil
    }

    private static func contains(_ text: String, _ query: String) -> Bool {
        if text.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil { return true }
        let words = query.split(separator: " ").map(String.init).filter { $0.count > 2 }
        return words.count > 1 && words.allSatisfy { text.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
    }
}
