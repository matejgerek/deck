import Accelerate
import AVFoundation
import DeckCore
import Foundation

final class TrackBuffer {
    static let silenceThreshold: Float = 0.000_3
    private static let stagingFrames: AVAudioFrameCount = 16_384
    private static let primeFrames = Int(SegmentWriter.sampleRate * 0.15)
    private static let maxBacklogFrames = primeFrames + Int(SegmentWriter.sampleRate * 0.5)

    private(set) var level: Double = 0
    private(set) var lastSound: ContinuousClock.Instant
    private(set) var heardSound = false
    private(set) var inputRate: Double = 0
    private var ring: SampleRing?
    private var estimator = RateEstimator(rate: SegmentWriter.sampleRate)
    private var staging: AVAudioPCMBuffer?
    private var converter: AVAudioConverter?
    private var converted: AVAudioPCMBuffer?
    private var fifo: [Float] = []
    private var fifoHead = 0
    private var primed = false
    private var track: RecordingTrack
    private var droppedByEarlierRings = 0

    init(channel: String, now: ContinuousClock.Instant, previous: RecordingTrack? = nil) {
        lastSound = now
        track = previous ?? RecordingTrack(channel: channel)
        droppedByEarlierRings = track.droppedFrames
    }

    var diagnostics: RecordingTrack {
        var current = track
        current.droppedFrames = droppedByEarlierRings + (ring?.droppedFrames ?? 0)
        return current
    }

    func attach(_ ring: SampleRing) {
        detach()
        self.ring = ring
        estimator = RateEstimator(rate: ring.sampleRate)
        apply(rate: ring.sampleRate, reason: .attached)
    }

    func detach() {
        _ = pull(at: nil)
        droppedByEarlierRings += ring?.droppedFrames ?? 0
        ring = nil
    }

    func setRate(_ rate: Double) {
        guard ring != nil, rate > 0, rate != inputRate else { return }
        estimator.adopt(rate)
        apply(rate: rate, reason: .device)
    }

    var backlog: Int { fifo.count - fifoHead }

    func pull(at time: Double?) -> Float {
        guard let ring else { return 0 }
        if let time, let decided = estimator.observe(frames: ring.deliveredFrames, at: time) {
            apply(rate: decided, reason: .measured, measured: estimator.measured)
        }
        guard let staging, let samples = staging.floatChannelData?[0] else { return 0 }
        var sumOfSquares: Float = 0
        var total = 0
        while true {
            let count = ring.read(into: samples, maxFrames: Int(Self.stagingFrames))
            guard count > 0 else { break }
            staging.frameLength = AVAudioFrameCount(count)
            var chunkSquares: Float = 0
            vDSP_svesq(samples, 1, &chunkSquares, vDSP_Length(count))
            sumOfSquares += chunkSquares
            total += count
            append(staging)
        }
        return total > 0 ? (sumOfSquares / Float(total)).squareRoot() : 0
    }

    func meter(rms: Float, now: ContinuousClock.Instant) {
        if rms > Self.silenceThreshold {
            lastSound = now
            heardSound = true
        }
        let decibels = 20 * log10(Double(max(rms, 1e-9)))
        let target = min(max((decibels + 60) / 60, 0), 1)
        level = target >= level ? target : level * 0.75 + target * 0.25
    }

    func render(into destination: UnsafeMutablePointer<Float>, count: Int, flush: Bool) {
        if !primed && !flush {
            guard backlog >= Self.primeFrames else {
                destination.update(repeating: 0, count: count)
                if ring != nil { track.zeroFilledFrames += count }
                return
            }
            primed = true
        }
        if backlog > Self.maxBacklogFrames { fifoHead += backlog - Self.primeFrames }
        let available = min(count, backlog)
        if available > 0 {
            fifo.withUnsafeBufferPointer { source in
                if let base = source.baseAddress { destination.update(from: base + fifoHead, count: available) }
            }
        }
        if available < count {
            (destination + available).update(repeating: 0, count: count - available)
            if ring != nil && !flush { track.zeroFilledFrames += count - available }
            primed = false
        }
        fifoHead += available
        if fifoHead >= fifo.count {
            fifo.removeAll(keepingCapacity: true)
            fifoHead = 0
        } else if fifoHead >= 32_768 && fifoHead * 2 >= fifo.count {
            fifo.removeSubrange(0..<fifoHead)
            fifoHead = 0
        }
    }

    private func apply(rate: Double, reason: RateChangeReason, measured: Double? = nil) {
        guard rate > 0 else { return }
        let previous = inputRate
        configure(rate: rate)
        if track.initialSampleRate == nil { track.initialSampleRate = rate }
        track.rateChanges.append(RecordingRateChange(at: Date(), sampleRate: rate, reason: reason.rawValue, measuredRate: measured))
        let measuredText = measured.map { String(format: "%.0f", $0) } ?? "-"
        CaptureLog.logger.notice(
            """
            \(self.track.channel, privacy: .public) input rate \(previous, privacy: .public) -> \(rate, privacy: .public) Hz \
            (\(reason.rawValue, privacy: .public), measured \(measuredText, privacy: .public))
            """
        )
    }

    private func configure(rate: Double) {
        inputRate = rate
        let outputRate = SegmentWriter.sampleRate
        guard
            let input = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: rate, channels: 1, interleaved: false),
            let output = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: outputRate, channels: 1, interleaved: false)
        else { return }
        staging = AVAudioPCMBuffer(pcmFormat: input, frameCapacity: Self.stagingFrames)
        if rate == outputRate {
            converter = nil
            converted = nil
        } else {
            converter = AVAudioConverter(from: input, to: output)
            let capacity = AVAudioFrameCount(Double(Self.stagingFrames) * outputRate / rate) + 256
            converted = AVAudioPCMBuffer(pcmFormat: output, frameCapacity: capacity)
        }
    }

    private func append(_ input: AVAudioPCMBuffer) {
        guard let converter, let converted else {
            appendSamples(of: input)
            return
        }
        var supplied = false
        var error: NSError?
        converted.frameLength = 0
        _ = converter.convert(to: converted, error: &error) { _, status in
            if supplied {
                status.pointee = .noDataNow
                return nil
            }
            supplied = true
            status.pointee = .haveData
            return input
        }
        if let error { CaptureLog.logger.error("Resampling failed: \(error.localizedDescription, privacy: .public)") }
        appendSamples(of: converted)
    }

    private func appendSamples(of buffer: AVAudioPCMBuffer) {
        guard let samples = buffer.floatChannelData?[0] else { return }
        fifo.append(contentsOf: UnsafeBufferPointer(start: samples, count: Int(buffer.frameLength)))
    }
}
