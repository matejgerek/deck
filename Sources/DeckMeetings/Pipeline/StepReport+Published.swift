import DeckCore
import Foundation

extension StepReport {
    func published(for meeting: MeetingID) -> PipelineStepReport {
        PipelineStepReport(
            meeting: meeting,
            step: step,
            attempt: attempt ?? 1,
            error: errorCode,
            httpStatus: httpStatus,
            willRetry: willRetry ?? false,
            duration: .seconds(seconds),
            audio: audioSeconds.map { .seconds($0) },
            costUSD: costUSD,
            pieces: pieces,
            retriedPieces: retriedPieces,
            speakers: speakers,
            words: words,
            suggestions: suggestions
        )
    }
}
