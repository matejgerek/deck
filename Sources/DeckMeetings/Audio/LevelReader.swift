import AVFoundation
import Foundation

struct LevelReader: Sendable {
    func envelope(of layout: AudioLayout) throws(MeetingsError) -> LevelEnvelope? {
        guard layout.hasSeparateMic else { return nil }
        let count = Int(layout.duration / LevelEnvelope.window) + 1
        var mic = [Float](repeating: 0, count: count)
        var system = [Float](repeating: 0, count: count)
        for entry in layout.entries {
            let levels = try rms(of: entry)
            let offset = Int((entry.start / LevelEnvelope.window).rounded())
            for (channel, role) in entry.channels.enumerated() where role != .mixed && channel < levels.count {
                for (index, level) in levels[channel].enumerated() where offset + index < count {
                    if role == .mic {
                        mic[offset + index] = max(mic[offset + index], level)
                    } else {
                        system[offset + index] = max(system[offset + index], level)
                    }
                }
            }
        }
        return LevelEnvelope(mic: mic, system: system)
    }

    private func rms(of entry: AudioEntry) throws(MeetingsError) -> [[Float]] {
        var levels = Array(repeating: [Float](), count: entry.channels.count)
        var cursor = 0.0
        while cursor < entry.duration {
            let end = min(entry.duration, cursor + 60)
            let chunk = try rms(of: PCMSlice.read(entry.url, from: cursor, to: end))
            for channel in levels.indices where channel < chunk.count {
                levels[channel] += chunk[channel]
            }
            cursor = end
        }
        return levels
    }

    private func rms(of buffer: AVAudioPCMBuffer) -> [[Float]] {
        guard let channels = buffer.floatChannelData else { return [] }
        let frames = Int(buffer.frameLength)
        let step = max(1, Int(buffer.format.sampleRate * LevelEnvelope.window))
        return (0..<Int(buffer.format.channelCount)).map { channel in
            let samples = channels[channel]
            var levels: [Float] = []
            var start = 0
            while start < frames {
                let end = min(frames, start + step)
                var sum: Float = 0
                for index in start..<end {
                    sum += samples[index] * samples[index]
                }
                levels.append((sum / Float(end - start)).squareRoot())
                start = end
            }
            return levels
        }
    }
}
