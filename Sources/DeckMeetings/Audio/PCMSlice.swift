import AVFoundation

enum PCMSlice {
    static func read(_ url: URL, from start: Double, to end: Double) throws(MeetingsError) -> AVAudioPCMBuffer {
        do {
            let file = try AVAudioFile(forReading: url)
            let rate = file.processingFormat.sampleRate
            let first = max(0, min(file.length, AVAudioFramePosition(start * rate)))
            let last = max(first, min(file.length, AVAudioFramePosition(end * rate)))
            let count = AVAudioFrameCount(last - first)
            guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: max(count, 1)) else {
                throw MeetingsError.audioUnreadable(url.lastPathComponent)
            }
            file.framePosition = first
            if count > 0 {
                try file.read(into: buffer, frameCount: count)
            }
            return buffer
        } catch {
            throw .audioUnreadable("\(url.lastPathComponent): \(error)")
        }
    }
}
