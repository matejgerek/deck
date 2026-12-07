import DeckCore
import Foundation

struct LanguageHints: Hashable, Sendable {
    var meeting: [String] = []
    var recent: [String] = []

    func forRetry(detected: [String]) -> [String] {
        [detected, meeting, recent].first { !$0.isEmpty } ?? []
    }

    static func recent(from meetings: [Meeting], excluding id: MeetingID, limit: Int = 20) -> [String] {
        let sample = meetings
            .filter { $0.id != id && !$0.languages.isEmpty }
            .sorted { $0.start > $1.start }
            .prefix(limit)
        var counts: [String: Int] = [:]
        for meeting in sample {
            for language in Set(meeting.languages) { counts[language, default: 0] += 1 }
        }
        let needed = max(1, Double(sample.count) / 3)
        return counts.filter { Double($0.value) >= needed }
            .sorted { ($0.value, $1.key) > ($1.value, $0.key) }
            .prefix(3)
            .map(\.key)
    }
}
