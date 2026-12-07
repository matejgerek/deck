@testable import DeckMeetings
import Foundation

struct SpendingExtractor: Extractor {
    let ledger: SpendLedger

    var name: String { "test" }
    var isReady: Bool { true }

    func extract(_ input: ExtractionInput) async throws(MeetingsError) -> Extraction {
        await ledger.record(SpendEntry(
            date: Date(), key: "summary", model: "test", audioSeconds: 0, costUSD: 0.25, inputTokens: 1, outputTokens: 1,
            meeting: SpendContext.meeting, step: .summary, provider: .claude, basis: .reportedAPIEquivalent
        ))
        return Extraction(summary: ["Done"], suggestedTodos: [], speakers: [], languages: [])
    }
}
