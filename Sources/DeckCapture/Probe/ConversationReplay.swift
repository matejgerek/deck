import AVFoundation
import DeckCore
import Foundation

public struct ConversationReplay: Sendable {
    public static let tick = VoiceActivity.tick

    public let startedAt: Date
    public let inConversation: [Bool]
    public let segmentsRead: Int
    public let segmentsMissing: [String]

    public init(folder: URL, journal: URL, audioFolders: [URL]) throws(CaptureError) {
        let segments: [RecordingSegment]
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            segments = try decoder.decode(RecordingJournal.self, from: Data(contentsOf: journal)).segments.sorted { $0.index < $1.index }
        } catch {
            throw .journalUnreadable(error.localizedDescription)
        }
        var detector = ConversationDetector()
        var ticks: [Bool] = []
        var missing: [String] = []
        var read = 0
        for segment in segments {
            let candidates = ([folder] + audioFolders).map { $0.appending(path: segment.file) }
            guard
                let url = candidates.first(where: { FileManager.default.fileExists(atPath: $0.path(percentEncoded: false)) }),
                let file = try? AVAudioFile(forReading: url)
            else {
                missing.append(segment.file)
                continue
            }
            read += 1
            Self.replay(file, through: &detector) { ticks.append($0) }
        }
        startedAt = segments.first?.startedAt ?? Date(timeIntervalSince1970: 0)
        inConversation = ticks
        segmentsRead = read
        segmentsMissing = missing
    }

    private static func replay(_ file: AVAudioFile, through detector: inout ConversationDetector, emit: (Bool) -> Void) {
        let frames = AVAudioFrameCount((file.processingFormat.sampleRate * tick).rounded())
        guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: frames) else { return }
        while (try? file.read(into: buffer, frameCount: frames)) != nil,
              buffer.frameLength == frames,
              let channels = buffer.floatChannelData {
            let count = Int(frames)
            let mic = rms(channels[0], count: count)
            let system = buffer.format.channelCount > 1 ? rms(channels[1], count: count) : 0
            detector.observe(microphone: mic, system: system)
            emit(detector.inConversation)
        }
    }

    private static func rms(_ samples: UnsafePointer<Float>, count: Int) -> Float {
        var sumOfSquares: Float = 0
        for index in 0..<count { sumOfSquares += samples[index] * samples[index] }
        return (sumOfSquares / Float(count)).squareRoot()
    }
}
