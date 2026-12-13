import DeckCore
import Foundation

public actor FixtureMeetingPipeline: MeetingPipeline {
    private let failure: FixtureFailure
    private let broadcaster = Broadcaster<Void>()
    private var details: [MeetingDetail]
    private var created = 0
    private var trashed: [MeetingDetail] = []
    private let stepLength: Duration = .milliseconds(1800)

    init(details: [MeetingDetail], failure: FixtureFailure) {
        self.details = details
        self.failure = failure
    }

    public nonisolated var changes: AsyncStream<Void> { broadcaster.stream() }
    public nonisolated var stepReports: AsyncStream<PipelineStepReport> { AsyncStream { $0.finish() } }

    public var health: Health {
        switch failure {
        case .none: .ok
        case .unavailable: .unavailable(reason: "Transcription isn't set up", fix: .inSettings("Add a Gemini API key in Settings"))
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
        await run(PipelineStep.allCases, of: meeting)
    }

    public func resumePending() async {}

    public func discard(_ meeting: MeetingID) async throws -> URL? {
        try check()
        trashed += details.filter { $0.meeting.id == meeting }
        details.removeAll { $0.meeting.id == meeting }
        broadcaster.send(())
        return nil
    }

    public func restore(_ meeting: MeetingID, from trashed: URL?) async throws {
        try check()
        details += self.trashed.filter { $0.meeting.id == meeting }
        self.trashed.removeAll { $0.meeting.id == meeting }
        broadcaster.send(())
    }

    public func retry(_ step: PipelineStep, of meeting: MeetingID) async {
        await run(Array(PipelineStep.allCases.drop(while: { $0 != step })), of: meeting)
    }

    private func run(_ steps: [PipelineStep], of meeting: MeetingID) async {
        guard let first = details.firstIndex(where: { $0.meeting.id == meeting }) else { return }
        if details[first].meeting.duration == nil {
            details[first].meeting.duration = .seconds(Date().timeIntervalSince(details[first].meeting.start))
        }
        for step in steps {
            update(meeting) { $0.meeting.state = .processing(step) }
            try? await Task.sleep(for: stepLength)
            if failure != .none {
                update(meeting) { $0.meeting.state = .failed(step, reason: "Simulated failure") }
                return
            }
        }
        update(meeting) { detail in
            if detail.summary == nil {
                detail = FixtureMeetings.recorded(detail.meeting)
            }
            detail.meeting.state = .ready
        }
    }

    private func update(_ meeting: MeetingID, _ change: (inout MeetingDetail) -> Void) {
        guard let index = details.firstIndex(where: { $0.meeting.id == meeting }) else { return }
        change(&details[index])
        broadcaster.send(())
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

    public func renameSpeaker(_ name: String, to newName: String, in meeting: MeetingID) async throws {
        try check()
        guard let index = details.firstIndex(where: { $0.meeting.id == meeting }), var transcript = details[index].transcript else {
            throw FixtureError.notFound
        }
        for line in transcript.lines.indices where transcript.lines[line].speaker.name == name {
            transcript.lines[line].speaker.name = newName
        }
        details[index].transcript = transcript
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

    public func spending() async -> Spending {
        let costs = details.compactMap(\.cost)
        guard !costs.isEmpty else { return Spending() }
        let total = CostBreakdown(
            transcriptUSD: costs.compactMap(\.transcriptUSD).reduce(0, +),
            summaryUSD: costs.compactMap(\.summaryUSD).reduce(0, +)
        )
        return Spending(thisMonth: total, allTime: total)
    }

    private func check() throws {
        switch failure {
        case .none: return
        case .unavailable: throw FixtureError.unavailable
        case .failing: throw FixtureError.simulatedFailure
        }
    }
}
