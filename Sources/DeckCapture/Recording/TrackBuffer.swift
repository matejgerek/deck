import AVFoundation
import Foundation

final class TrackBuffer {
    static let silenceThreshold: Float = 0.000_3
    private static let stagingFrames: AVAudioFrameCount = 16_384
    private static let primeFrames = Int(SegmentWriter.sampleRate * 0.15)
    private static let maxBacklogFrames = primeFrames + Int(SegmentWriter.sampleRate * 0.5)

    private(set) var level: Double = 0
    private(set) var lastSound: ContinuousClock.Instant
    private(set) var heardSound = false
    private var ring: SampleRing?
    private var staging: AVAudioPCMBuffer?
    private var converter: AVAudioConverter?
    private var converted: AVAudioPCMBuffer?
    private var fifo: [Float] = []
    private var primed = false

    init(now: ContinuousClock.Instant) {
        lastSound = now
    }

    var isAttached: Bool { ring != nil }

    func attach(_ ring: SampleRing) {
        _ = pull()
        self.ring = ring
        let outputRate = SegmentWriter.sampleRate
        guard
            let input = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: ring.sampleRate, channels: 1, interleaved: false),
            let output = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: outputRate, channels: 1, interleaved: false)
        else { return }
        staging = AVAudioPCMBuffer(pcmFormat: input, frameCapacity: Self.stagingFrames)
        if ring.sampleRate == outputRate {
            converter = nil
            converted = nil
        } else {
            converter = AVAudioConverter(from: input, to: output)
            let capacity = AVAudioFrameCount(Double(Self.stagingFrames) * outputRate / ring.sampleRate) + 256
            converted = AVAudioPCMBuffer(pcmFormat: output, frameCapacity: capacity)
        }
    }

    func detach() {
        _ = pull()
        ring = nil
    }

    var backlog: Int { fifo.count }

    func pull() -> Float {
        guard let ring, let staging, let samples = staging.floatChannelData?[0] else { return 0 }
        var sumOfSquares: Float = 0
        var total = 0
        while true {
            let count = ring.read(into: samples, maxFrames: Int(Self.stagingFrames))
            guard count > 0 else { break }
            staging.frameLength = AVAudioFrameCount(count)
            for index in 0..<count { sumOfSquares += samples[index] * samples[index] }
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
            guard fifo.count >= Self.primeFrames else {
                destination.update(repeating: 0, count: count)
                return
            }
            primed = true
        }
        if fifo.count > Self.maxBacklogFrames { fifo.removeFirst(fifo.count - Self.primeFrames) }
        let available = min(count, fifo.count)
        fifo.withUnsafeBufferPointer { source in
            if let base = source.baseAddress { destination.update(from: base, count: available) }
        }
        if available < count {
            (destination + available).update(repeating: 0, count: count - available)
            primed = false
        }
        fifo.removeFirst(available)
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
