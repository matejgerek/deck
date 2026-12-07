import DeckCore
@testable import DeckMeetings
import Foundation
import Testing

struct SpendRecordingTests {
    private let base = FileManager.default.temporaryDirectory
        .appending(path: "DeckTests-\(UUID().uuidString)", directoryHint: .isDirectory)

    @Test func tagsWhatAStepSpendsWithItsMeeting() async throws {
        let library = MeetingLibrary(base: base)
        let ledger = SpendLedger(url: library.spendURL)
        let id = MeetingID("2026-12-07-100000-abcdef")
        let folder = library.folder(id)
        try folder.write(MeetingFile(
            id: id, title: "Weekly", start: Date(), event: nil, people: [], languages: [],
            durationSeconds: 60, audioFolder: nil, recording: false, created: Date()
        ))
        try folder.write(TranscriptFile(
            speakers: [], lines: [], languages: [], provider: "test", audioSeconds: 60, pieces: 1, created: Date()
        ))
        let pipeline = LocalMeetingPipeline(
            library: library,
            transcriber: GeminiTranscriber(apiKey: { nil }),
            extractor: SpendingExtractor(ledger: ledger),
            userName: { nil },
            timeouts: PipelineTimeouts(),
            audioLimit: nil,
            ledger: ledger
        )
        #expect(try await pipeline.meeting(id).cost == nil)
        #expect(await pipeline.run(.summary, of: id))
        #expect(try await pipeline.meeting(id).cost == CostBreakdown(summaryUSD: 0.25))
        #expect(await pipeline.spending().allTime == CostBreakdown(summaryUSD: 0.25))
        #expect(await ledger.entries().first?.meeting == id)
    }
}
