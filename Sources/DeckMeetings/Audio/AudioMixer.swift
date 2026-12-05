import AVFoundation
import Foundation

struct AudioMixer: Sendable {
    var sampleRate: Double = 16_000
    var bitRate: Int = 32_000
    var window: Double = 60

    func export(
        _ layout: AudioLayout,
        from start: Double,
        to end: Double,
        gains: [AudioRole: Float],
        into url: URL
    ) throws(MeetingsError) {
        guard let mono = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: sampleRate, channels: 1, interleaved: false) else {
            throw .audioExportFailed("format")
        }
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: sampleRate,
            AVNumberOfChannelsKey: 1,
            AVEncoderBitRateKey: bitRate,
        ]
        try? FileManager.default.removeItem(at: url)
        let output: AVAudioFile
        do {
            output = try AVAudioFile(forWriting: url, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false)
        } catch {
            throw .audioExportFailed("open \(url.lastPathComponent): \(error)")
        }
        var cursor = start
        while cursor < end - 0.001 {
            let windowEnd = min(end, cursor + window)
            let frames = Int(((windowEnd - cursor) * sampleRate).rounded())
            var mix = [Float](repeating: 0, count: frames)
            for entry in layout.entries where entry.overlaps(cursor, windowEnd) {
                let sliceStart = max(cursor, entry.start)
                let sliceEnd = min(windowEnd, entry.end)
                let channels = try read(entry, from: sliceStart - entry.start, to: sliceEnd - entry.start)
                let offset = Int(((sliceStart - cursor) * sampleRate).rounded())
                for (channel, samples) in channels.enumerated() {
                    let weight = entry.weight(of: channel, gains: gains)
                    let count = min(samples.count, frames - offset)
                    guard count > 0, weight > 0 else { continue }
                    for index in 0..<count {
                        mix[offset + index] += samples[index] * weight
                    }
                }
            }
            try write(mix, format: mono, to: output)
            cursor = windowEnd
        }
        output.close()
    }

    private func write(_ samples: [Float], format: AVAudioFormat, to file: AVAudioFile) throws(MeetingsError) {
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData?[0] else { throw .audioExportFailed("buffer") }
        for (index, sample) in samples.enumerated() {
            channel[index] = max(-1, min(1, sample))
        }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        do {
            try file.write(from: buffer)
        } catch {
            throw .audioExportFailed("write: \(error)")
        }
    }

    private func read(_ entry: AudioEntry, from start: Double, to end: Double) throws(MeetingsError) -> [[Float]] {
        let input = try PCMSlice.read(entry.url, from: start, to: end)
        let channelCount = input.format.channelCount
        guard let target = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: sampleRate,
            channels: channelCount,
            interleaved: false
        ), let converter = AVAudioConverter(from: input.format, to: target) else {
            throw .audioExportFailed("converter")
        }
        let capacity = AVAudioFrameCount(Double(input.frameLength) * sampleRate / input.format.sampleRate) + 4096
        guard let converted = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: capacity) else { throw .audioExportFailed("buffer") }
        let feeder = PCMFeeder(buffer: input)
        var failure: NSError?
        let status = converter.convert(to: converted, error: &failure) { _, state in
            feeder.next(state)
        }
        guard status != .error, let data = converted.floatChannelData else {
            throw .audioExportFailed("convert: \(failure.map(String.init(describing:)) ?? "unknown")")
        }
        return (0..<Int(channelCount)).map { channel in
            Array(UnsafeBufferPointer(start: data[channel], count: Int(converted.frameLength)))
        }
    }
}
