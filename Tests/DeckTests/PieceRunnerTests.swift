@testable import DeckMeetings
import Foundation
import Testing

struct PieceRunnerTests {
    private let plan = PiecePlan(index: 2, start: 570, end: 870, baseKey: "base", speechSeconds: 240)
    private let audio: () throws(MeetingsError) -> URL = { URL(fileURLWithPath: "/dev/null") }

    @Test func healthyPieceIsRequestedOnce() async throws {
        let fake = FakeTranscriber(responses: [FakeTranscriber.transcript(words: 500)])
        let runner = PieceRunner(transcriber: fake)
        let attempt = try await runner.first(plan, languages: [], audio: audio)
        let retried = try await runner.retry(attempt, languages: ["sk"], audio: audio)
        #expect(!attempt.coverage.isThin)
        #expect(fake.requests.count == 1)
        #expect(retried.requests == 1)
        #expect(!retried.retried)
        #expect(retried.incomplete == nil)
    }

    @Test func thinPieceIsAskedAgainWithTheLanguageHint() async throws {
        let fake = FakeTranscriber(responses: [FakeTranscriber.transcript(words: 29), FakeTranscriber.transcript(words: 480)])
        let runner = PieceRunner(transcriber: fake)
        let attempt = try await runner.first(plan, languages: [], audio: audio)
        #expect(attempt.coverage.isThin)
        let retried = try await runner.retry(attempt, languages: ["sk"], audio: audio)
        #expect(fake.requests.map(\.languages) == [[], ["sk"]])
        #expect(fake.requests.map(\.key) == ["base", PieceKey.hinted("base", languages: ["sk"])])
        #expect(retried.transcript.wordCount == 480)
        #expect(retried.piece.languages == ["sk"])
        #expect(retried.requests == 2)
        #expect(retried.incomplete == nil)
    }

    @Test func thinCachedResponseIsNotTrustedAndTheRetrySkipsTheCache() async throws {
        let fake = FakeTranscriber(
            responses: [FakeTranscriber.transcript(words: 450)],
            cache: ["base": FakeTranscriber.transcript(words: 20)]
        )
        let runner = PieceRunner(transcriber: fake)
        let attempt = try await runner.first(plan, languages: [], audio: audio)
        #expect(attempt.cachedHits == 1)
        #expect(attempt.coverage.isThin)
        let retried = try await runner.retry(attempt, languages: [], audio: audio)
        #expect(fake.cacheLookups == ["base"])
        #expect(fake.requests.map(\.key) == ["base"])
        #expect(retried.transcript.wordCount == 450)
        #expect(!retried.coverage.isThin)
    }

    @Test func healthyCachedRetryAvoidsANewRequest() async throws {
        let hinted = PieceKey.hinted("base", languages: ["sk"])
        let fake = FakeTranscriber(cache: ["base": FakeTranscriber.transcript(words: 10), hinted: FakeTranscriber.transcript(words: 400)])
        let runner = PieceRunner(transcriber: fake)
        let attempt = try await runner.first(plan, languages: [], audio: audio)
        let retried = try await runner.retry(attempt, languages: ["sk"], audio: audio)
        #expect(fake.requests.isEmpty)
        #expect(retried.transcript.wordCount == 400)
        #expect(retried.cachedHits == 2)
    }

    @Test func thinCachedRetryIsRequestedAfresh() async throws {
        let hinted = PieceKey.hinted("base", languages: ["sk"])
        let fake = FakeTranscriber(
            responses: [FakeTranscriber.transcript(words: 420)],
            cache: ["base": FakeTranscriber.transcript(words: 10), hinted: FakeTranscriber.transcript(words: 12)]
        )
        let runner = PieceRunner(transcriber: fake)
        let attempt = try await runner.first(plan, languages: [], audio: audio)
        let retried = try await runner.retry(attempt, languages: ["sk"], audio: audio)
        #expect(fake.requests.map(\.key) == [hinted])
        #expect(retried.transcript.wordCount == 420)
    }

    @Test func stillThinKeepsTheBetterResultAndIsMarkedIncomplete() async throws {
        let fake = FakeTranscriber(responses: [FakeTranscriber.transcript(words: 29), FakeTranscriber.transcript(words: 60)])
        let runner = PieceRunner(transcriber: fake)
        let attempt = try await runner.first(plan, languages: [], audio: audio)
        let retried = try await runner.retry(attempt, languages: ["sk"], audio: audio)
        #expect(retried.transcript.wordCount == 60)
        #expect(retried.incomplete == IncompletePiece(start: 570, end: 870, speechSeconds: 240, words: 60))
    }

    @Test func worseRetryIsDiscarded() async throws {
        let fake = FakeTranscriber(responses: [FakeTranscriber.transcript(words: 40), FakeTranscriber.transcript(words: 5)])
        let runner = PieceRunner(transcriber: fake)
        let attempt = try await runner.first(plan, languages: [], audio: audio)
        let retried = try await runner.retry(attempt, languages: ["sk"], audio: audio)
        #expect(retried.transcript.wordCount == 40)
        #expect(retried.piece.languages.isEmpty)
        #expect(retried.requests == 2)
        #expect(retried.incomplete?.words == 40)
    }

    @Test func retriesOnlyOnce() async throws {
        let fake = FakeTranscriber(responses: [FakeTranscriber.transcript(words: 1), FakeTranscriber.transcript(words: 2)])
        let runner = PieceRunner(transcriber: fake)
        let attempt = try await runner.first(plan, languages: [], audio: audio)
        let once = try await runner.retry(attempt, languages: [], audio: audio)
        let twice = try await runner.retry(once, languages: [], audio: audio)
        #expect(fake.requests.count == 2)
        #expect(twice.requests == 2)
    }

    @Test func failedRetryKeepsTheFirstResult() async throws {
        let cachedThin = ["base": FakeTranscriber.transcript(words: 3)]
        let fake = FakeTranscriber(cache: cachedThin, failure: .requestFailed(status: 503, message: "busy"))
        let runner = PieceRunner(transcriber: fake)
        let attempt = try await runner.first(plan, languages: [], audio: audio)
        let retried = try await runner.retry(attempt, languages: ["sk"], audio: audio)
        #expect(retried.transcript.wordCount == 3)
        #expect(retried.incomplete != nil)
    }

    @Test func timeoutDuringRetryStillStopsTheStep() async {
        let fake = FakeTranscriber(cache: ["base": FakeTranscriber.transcript(words: 3)], failure: .timedOut(.transcript))
        let runner = PieceRunner(transcriber: fake)
        await #expect(throws: MeetingsError.self) {
            let attempt = try await runner.first(plan, languages: [], audio: audio)
            _ = try await runner.retry(attempt, languages: [], audio: audio)
        }
    }

    @Test func quietPieceIsNeverRetried() async throws {
        let quiet = PiecePlan(index: 0, start: 0, end: 300, baseKey: "quiet", speechSeconds: 20)
        let fake = FakeTranscriber(responses: [FakeTranscriber.transcript(words: 0)])
        let runner = PieceRunner(transcriber: fake)
        let attempt = try await runner.first(quiet, languages: [], audio: audio)
        let retried = try await runner.retry(attempt, languages: ["sk"], audio: audio)
        #expect(fake.requests.count == 1)
        #expect(retried.incomplete == nil)
    }
}
