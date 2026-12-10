import Foundation

struct PieceRunner: Sendable {
    let transcriber: any TranscriptionProvider
    var check = CoverageCheck()

    func first(
        _ plan: PiecePlan,
        languages: [String],
        vocabulary: TranscriptionVocabulary = TranscriptionVocabulary(),
        audio: () throws(MeetingsError) -> URL
    ) async throws(MeetingsError) -> PieceAttempt {
        let piece = plan.piece(languages: languages, vocabulary: vocabulary)
        if let cached = await transcriber.cached(piece) {
            let coverage = check.evaluate(cached, speechSeconds: plan.speechSeconds)
            return PieceAttempt(plan: plan, piece: piece, transcript: cached, coverage: coverage, usage: cached.usage, cachedHits: 1)
        }
        let fresh = try await transcriber.transcribe(piece, audio: audio())
        let coverage = check.evaluate(fresh, speechSeconds: plan.speechSeconds)
        return PieceAttempt(plan: plan, piece: piece, transcript: fresh, coverage: coverage, usage: fresh.usage, requests: 1)
    }

    func retry(
        _ attempt: PieceAttempt,
        languages: [String],
        vocabulary: TranscriptionVocabulary = TranscriptionVocabulary(),
        audio: () throws(MeetingsError) -> URL
    ) async throws(MeetingsError) -> PieceAttempt {
        guard attempt.coverage.isThin, !attempt.retried else { return attempt }
        var result = attempt
        result.retried = true
        let piece = attempt.plan.piece(languages: languages, vocabulary: vocabulary)
        if piece.key != attempt.piece.key, let cached = await transcriber.cached(piece) {
            let coverage = check.evaluate(cached, speechSeconds: attempt.plan.speechSeconds)
            if !coverage.isThin {
                result.cachedHits += 1
                result.usage += cached.usage
                return adopt(cached, piece: piece, coverage: coverage, into: result)
            }
        }
        let fresh: PieceTranscript
        do {
            fresh = try await transcriber.transcribe(piece, audio: audio())
        } catch {
            if case .timedOut = error { throw error }
            MeetingsLog.logger.error("Retrying piece \(attempt.plan.index) failed: \(error.reason, privacy: .public)")
            return result
        }
        result.requests += 1
        result.usage += fresh.usage
        let coverage = check.evaluate(fresh, speechSeconds: attempt.plan.speechSeconds)
        guard fresh.wordCount > attempt.transcript.wordCount else { return result }
        return adopt(fresh, piece: piece, coverage: coverage, into: result)
    }

    private func adopt(
        _ transcript: PieceTranscript,
        piece: TranscriptionPiece,
        coverage: PieceCoverage,
        into attempt: PieceAttempt
    ) -> PieceAttempt {
        var adopted = attempt
        adopted.piece = piece
        adopted.transcript = transcript
        adopted.coverage = coverage
        return adopted
    }
}
