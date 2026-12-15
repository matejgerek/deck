import Foundation

// An engine can report itself running while its input never calls back, so the watch judges the microphone by
// whether frames arrive, not by the engine's state.
struct MicrophoneStallWatch: Sendable {
    enum Verdict {
        case fine
        case reopen(after: Duration)
        case giveUp(after: Duration)
    }

    private let tuning: CaptureTuning
    private var adoptedAt: ContinuousClock.Instant?
    private var heardAt: ContinuousClock.Instant?
    private var frames = 0
    private var consecutiveReopens = 0
    private(set) var report = MicrophoneWatchReport()

    init(tuning: CaptureTuning) {
        self.tuning = tuning
    }

    mutating func adopted(now: ContinuousClock.Instant) {
        adoptedAt = now
        heardAt = nil
        frames = 0
    }

    mutating func released(frames delivered: Int, now: ContinuousClock.Instant) {
        _ = silence(frames: delivered, now: now)
        adoptedAt = nil
    }

    mutating func check(frames delivered: Int, now: ContinuousClock.Instant) -> Verdict {
        guard
            let silence = silence(frames: delivered, now: now),
            tuning.reopensSilentMicrophone,
            silence >= tuning.microphoneStallLimit
        else { return .fine }
        guard consecutiveReopens < tuning.stallReopenLimit else {
            consecutiveReopens = 0
            return .giveUp(after: silence)
        }
        consecutiveReopens += 1
        report.reopens += 1
        return .reopen(after: silence)
    }

    mutating func finish(frames delivered: Int?, now: ContinuousClock.Instant) {
        guard let delivered, let silence = silence(frames: delivered, now: now) else {
            report.deliveringAtEnd = false
            return
        }
        report.deliveringAtEnd = silence < tuning.microphoneStallLimit
    }

    private mutating func silence(frames delivered: Int, now: ContinuousClock.Instant) -> Duration? {
        guard let adoptedAt else { return nil }
        if delivered > frames {
            frames = delivered
            heardAt = now
            consecutiveReopens = 0
            return .zero
        }
        let silence = (heardAt ?? adoptedAt).duration(to: now)
        report.longestSilenceSeconds = max(report.longestSilenceSeconds, Double(CaptureSession.milliseconds(silence)) / 1_000)
        return silence
    }
}
