@testable import DeckMeetings
import Foundation
import Synchronization

final class FakeTranscriber: TranscriptionProvider {
    struct State: Sendable {
        var cache: [String: PieceTranscript] = [:]
        var responses: [PieceTranscript] = []
        var failure: MeetingsError?
        var requests: [TranscriptionPiece] = []
        var cacheLookups: [String] = []
    }

    let name = "fake"
    let settingsKey = "fake"
    let isReady = true
    let limits = TranscriptionLimits(
        pieceSeconds: 300,
        maximumPieceSeconds: 360,
        overlapSeconds: 15,
        maximumRequestBytes: 1_000_000,
        sampleRate: 16_000,
        bitRate: 32_000
    )
    private let state = Mutex(State())

    init(responses: [PieceTranscript] = [], cache: [String: PieceTranscript] = [:], failure: MeetingsError? = nil) {
        state.withLock {
            $0.responses = responses
            $0.cache = cache
            $0.failure = failure
        }
    }

    var requests: [TranscriptionPiece] { state.withLock { $0.requests } }
    var cacheLookups: [String] { state.withLock { $0.cacheLookups } }

    func cached(_ piece: TranscriptionPiece) async -> PieceTranscript? {
        state.withLock { state in
            state.cacheLookups.append(piece.key)
            return state.cache[piece.key]
        }
    }

    func transcribe(_ piece: TranscriptionPiece, audio: URL) async throws(MeetingsError) -> PieceTranscript {
        let result: Result<PieceTranscript, MeetingsError> = state.withLock { state in
            state.requests.append(piece)
            if let failure = state.failure { return .failure(failure) }
            let next = state.responses.isEmpty ? FakeTranscriber.transcript(words: 0) : state.responses.removeFirst()
            state.cache[piece.key] = next
            return .success(next)
        }
        return try result.get()
    }

    static func transcript(words: Int, language: String? = "sk", speaker: String = "spk_1") -> PieceTranscript {
        let list = (0..<words).map { PieceWord(text: "w\($0)", start: Double($0) * 0.4, end: Double($0) * 0.4 + 0.3) }
        let turn = PieceTurn(speaker: speaker, start: 0, end: list.last?.end ?? 0, text: "", language: language, words: list)
        return PieceTranscript(turns: words > 0 ? [turn] : [], usage: TranscriptionUsage.zero)
    }
}
