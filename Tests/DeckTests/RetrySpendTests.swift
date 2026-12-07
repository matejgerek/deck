import DeckCore
@testable import DeckMeetings
import Foundation
import Testing

struct RetrySpendTests {
    private let folder = FileManager.default.temporaryDirectory
        .appending(path: "DeckTests-\(UUID().uuidString)", directoryHint: .isDirectory)

    @Test func thinPieceRetriesAreRecordedWithTheirMeeting() async throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let audio = folder.appending(path: "piece.m4a")
        try Data(repeating: 0, count: 64).write(to: audio)
        let ledger = SpendLedger(url: folder.appending(path: "spend.json"))
        let transcriber = GeminiTranscriber(apiKey: { "test" }, ledger: ledger, session: GeminiStub.session)
        let runner = PieceRunner(transcriber: transcriber)
        let plan = PiecePlan(index: 0, start: 0, end: 300, baseKey: "base", speechSeconds: 240)
        let id = MeetingID("2026-12-07-100000-abcdef")
        let attempt = try await SpendContext.$meeting.withValue(id) {
            try await Deadline.run(seconds: 30, step: .transcript) {
                let first = try await runner.first(plan, languages: [], audio: { audio })
                return try await runner.retry(first, languages: [], audio: { audio })
            }
        }
        #expect(attempt.retried)
        #expect(attempt.requests == 2)
        let entries = await ledger.entries()
        #expect(entries.count == 2)
        #expect(entries.allSatisfy { $0.meeting == id && $0.step == .transcript && $0.provider == .gemini })
        let cost = try #require(await ledger.cost(of: id)?.transcriptUSD)
        #expect(abs(cost - 2 * 0.0204) < 1e-9)
    }
}
