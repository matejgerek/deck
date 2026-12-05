import DeckCore
import Foundation

public actor FixtureMeetingPipeline: MeetingPipeline {
    private let failure: FixtureFailure
    private let broadcaster = Broadcaster<Void>()
    private var details: [MeetingDetail]
    private var created = 0

    init(details: [MeetingDetail], failure: FixtureFailure) {
        self.details = details
        self.failure = failure
    }

    public nonisolated var changes: AsyncStream<Void> { broadcaster.stream() }

    public var health: Health {
        switch failure {
        case .none: .ok
        case .unavailable: .unavailable(reason: "Transcription isn't set up", fix: HealthFix(title: "Add a Gemini API key"))
        case .failing: .degraded(reason: "Simulated failure")
        }
    }

    public func newMeeting(_ draft: MeetingDraft) async throws -> Meeting {
        try check()
        created += 1
        let id = MeetingID("fixture-meeting-\(created)")
        let meeting = Meeting(
            id: id,
            title: draft.title,
            start: draft.start,
            event: draft.event,
            people: draft.people,
            state: .recording,
            audioFolder: FileManager.default.temporaryDirectory.appending(path: "DeckFixtures/\(id.rawValue)")
        )
        details.insert(MeetingDetail(meeting: meeting), at: 0)
        broadcaster.send(())
        return meeting
    }

    public func process(_ meeting: MeetingID) async {
        guard let index = details.firstIndex(where: { $0.meeting.id == meeting }) else { return }
        details[index].meeting.state = failure == .none ? .ready : .failed(.transcript, reason: "Simulated failure")
        broadcaster.send(())
    }

    public func retry(_ step: PipelineStep, of meeting: MeetingID) async {
        await process(meeting)
    }

    public func meetings() async throws -> [Meeting] {
        try check()
        return details.map(\.meeting)
    }

    public func meeting(_ id: MeetingID) async throws -> MeetingDetail {
        try check()
        guard let detail = details.first(where: { $0.meeting.id == id }) else { throw FixtureError.notFound }
        return detail
    }

    public func setSuggestionState(_ state: SuggestionState, of suggestion: SuggestionID, in meeting: MeetingID) async throws {
        try check()
        guard let index = details.firstIndex(where: { $0.meeting.id == meeting }),
              let item = details[index].suggestions.firstIndex(where: { $0.id == suggestion }) else {
            throw FixtureError.notFound
        }
        details[index].suggestions[item].state = state
        details[index].meeting.pendingSuggestions = details[index].suggestions.filter { $0.state == .pending }.count
        broadcaster.send(())
    }

    public func search(_ text: String) async throws -> [MeetingSearchHit] {
        try check()
        let words = text.lowercased().split(separator: " ").map(String.init)
        guard !words.isEmpty else { return [] }
        return details.compactMap { detail in
            let sentences = (detail.summary?.points ?? []) + (detail.transcript?.lines.map(\.text) ?? [])
            let haystack = ([detail.meeting.title] + detail.meeting.people + sentences).joined(separator: " ").lowercased()
            guard words.allSatisfy(haystack.contains) else { return nil }
            let sentence = sentences.first { line in words.contains { line.lowercased().contains($0) } }
            return MeetingSearchHit(meeting: detail.meeting, sentence: sentence ?? sentences.first ?? "")
        }
    }

    private func check() throws {
        switch failure {
        case .none: return
        case .unavailable: throw FixtureError.unavailable
        case .failing: throw FixtureError.simulatedFailure
        }
    }
}
