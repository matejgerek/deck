import CryptoKit
import DeckCore
import Foundation

struct SummaryStep: Sendable {
    let extractor: any Extractor
    let userName: @Sendable () -> String?

    func run(
        meeting: MeetingFile,
        transcript: TranscriptFile,
        previous: SummaryFile?
    ) async throws(MeetingsError) -> (SummaryFile, TranscriptFile, StepReport) {
        let started = Date()
        let user = userName().map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.flatMap { $0.isEmpty ? nil : $0 }
        let extraction = try await extractor.extract(ExtractionInput(
            title: meeting.title,
            date: meeting.start,
            people: meeting.people,
            userName: user,
            transcript: transcript
        ))
        let states = Dictionary((previous?.suggestions ?? []).map { ($0.id, $0.state) }, uniquingKeysWith: { first, _ in first })
        var seen = Set<SuggestionID>()
        let suggestions: [SummaryFileSuggestion] = extraction.suggestedTodos.compactMap { todo in
            let title = todo.title.trimmingCharacters(in: .whitespacesAndNewlines)
            let id = Self.id(meeting: meeting.id, title: title)
            guard !title.isEmpty, seen.insert(id).inserted else { return nil }
            let owner = todo.ownerName?.trimmingCharacters(in: .whitespacesAndNewlines)
            return SummaryFileSuggestion(
                id: id,
                title: title,
                ownerIsMe: todo.ownerIsMe,
                ownerName: todo.ownerIsMe ? nil : owner,
                due: todo.due.flatMap(Self.day),
                state: states[id] ?? .pending
            )
        }
        let points = extraction.summary.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let summary = SummaryFile(points: points, suggestions: suggestions, extractor: extractor.name, created: Date())
        var named = transcript
        let names = Dictionary(extraction.speakers.map { ($0.label, $0.name) }, uniquingKeysWith: { first, _ in first })
        var namedCount = 0
        for index in named.speakers.indices {
            guard let name = names[named.speakers[index].label]?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else {
                continue
            }
            named.speakers[index].name = name
            namedCount += 1
        }
        if let user, !named.speakers.contains(where: \.isMe),
           let position = named.speakers.firstIndex(where: { $0.name.localizedCaseInsensitiveContains(user) }) {
            named.speakers[position].isMe = true
        }
        for index in named.speakers.indices where named.speakers[index].isMe {
            named.speakers[index].name = user ?? "Me"
        }
        if named.languages.isEmpty {
            named.languages = extraction.languages
        }
        var report = StepReport(step: .summary)
        report.seconds = Date().timeIntervalSince(started)
        report.summaryPoints = points.count
        report.suggestions = suggestions.count
        report.suggestionsForMe = suggestions.filter(\.ownerIsMe).count
        report.suggestionsWithDue = suggestions.filter { $0.due != nil }.count
        report.namedSpeakers = namedCount
        report.languages = extraction.languages
        return (summary, named, report)
    }

    static func id(meeting: MeetingID, title: String) -> SuggestionID {
        let key = "\(meeting.rawValue)|\(WordKey.normalized(title))"
        let digest = SHA256.hash(data: Data(key.utf8)).prefix(8).map { String(format: "%02x", $0) }.joined()
        return SuggestionID("\(meeting.rawValue)-\(digest)")
    }

    static func day(_ text: String) -> Day? {
        let parts = text.prefix(10).split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, (1...12).contains(parts[1]), (1...31).contains(parts[2]) else { return nil }
        return Day(year: parts[0], month: parts[1], day: parts[2])
    }
}
