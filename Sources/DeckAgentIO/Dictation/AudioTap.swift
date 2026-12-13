@preconcurrency import AVFoundation
import Foundation
import Speech

enum AudioTap {
    static func block(
        from source: AVAudioFormat,
        to target: AVAudioFormat,
        into sink: AsyncStream<AnalyzerInput>.Continuation
    ) -> AVAudioNodeTapBlock? {
        if source == target {
            return { buffer, _ in sink.yield(AnalyzerInput(buffer: buffer)) }
        }
        guard let converter = AVAudioConverter(from: source, to: target) else { return nil }
        return { buffer, _ in
            if let converted = convert(buffer, with: converter, to: target) {
                sink.yield(AnalyzerInput(buffer: converted))
            }
        }
    }

    static func convert(
        _ buffer: AVAudioPCMBuffer,
        with converter: AVAudioConverter,
        to target: AVAudioFormat
    ) -> AVAudioPCMBuffer? {
        let ratio = target.sampleRate / buffer.format.sampleRate
        let capacity = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up)) + 1
        guard let output = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: capacity) else { return nil }
        var supplied = false
        let status = converter.convert(to: output, error: nil) { _, inputStatus in
            if supplied {
                inputStatus.pointee = .noDataNow
                return nil
            }
            supplied = true
            inputStatus.pointee = .haveData
            return buffer
        }
        guard status != .error, output.frameLength > 0 else { return nil }
        return output
    }
}
