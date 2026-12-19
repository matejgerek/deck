import AVFoundation
import DeckCore
import Foundation

final class SegmentWriter {
    static let sampleRate = 48_000.0
    static let segmentSeconds = 60
    static let chunkFrames = 9_600

    let folder: URL
    private(set) var journal: RecordingJournal
    private let format: AVAudioFormat
    private let buffer: AVAudioPCMBuffer
    private let sessionStartedAt: Date
    private var file: AVAudioFile?
    private var shadow: AVAudioFile?
    private var index: Int
    private var framesInSegment = 0
    private var sessionFrames = 0

    private var segmentFrames: Int { Self.segmentSeconds * Int(Self.sampleRate) }

    init(folder: URL, startedAt: Date) throws(CaptureError) {
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        } catch {
            throw .folderUnavailable(error.localizedDescription)
        }
        guard
            let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: Self.sampleRate, channels: 2, interleaved: false),
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(Self.chunkFrames))
        else { throw .encoderFailed("The recording format is unsupported.") }
        self.folder = folder
        self.format = format
        self.buffer = buffer
        sessionStartedAt = startedAt
        if var previous = try RecordingRecovery.recover(in: folder) {
            previous.phase = .recording
            previous.updatedAt = startedAt
            journal = previous
            let used = RecordingRecovery.finalizedIndices(in: folder).union(previous.segments.map(\.index))
            index = (used.max() ?? 0) + 1
        } else {
            journal = RecordingJournal(startedAt: startedAt, sampleRate: Self.sampleRate, segmentSeconds: Self.segmentSeconds)
            index = 1
        }
        try openSegment()
    }

    func append(left: UnsafePointer<Float>, right: UnsafePointer<Float>, count: Int) throws(CaptureError) {
        var offset = 0
        while offset < count {
            if file == nil { try openSegment() }
            let frames = min(count - offset, Self.chunkFrames, segmentFrames - framesInSegment)
            guard let channels = buffer.floatChannelData else { throw .encoderFailed("The audio buffer has no channels.") }
            channels[0].update(from: left + offset, count: frames)
            channels[1].update(from: right + offset, count: frames)
            buffer.frameLength = AVAudioFrameCount(frames)
            do {
                try file?.write(from: buffer)
            } catch {
                throw .encoderFailed(error.localizedDescription)
            }
            if (try? shadow?.write(from: buffer)) == nil { shadow = nil }
            offset += frames
            framesInSegment += frames
            sessionFrames += frames
            if framesInSegment >= segmentFrames { try closeSegment() }
        }
    }

    func record(tracks: [RecordingTrack]) {
        journal.tracks = tracks
    }

    func finish() throws(CaptureError) {
        if framesInSegment > 0 {
            try closeSegment()
        } else {
            closeFiles()
            try? FileManager.default.removeItem(at: folder.appendingPathComponent(RecordingJournal.partialFileName(forSegment: index)))
        }
        journal.phase = .finished
        journal.inProgress = nil
        journal.inProgressStartedAt = nil
        journal.updatedAt = Date()
        try journal.save(to: folder)
    }

    func finishAfterFailure() throws(CaptureError) {
        file?.close()
        file = nil
        shadow?.close()
        shadow = nil
        try journal.save(to: folder)
        if let recovered = try RecordingRecovery.recover(in: folder) { journal = recovered }
    }

    private func openSegment() throws(CaptureError) {
        let name = RecordingJournal.partialFileName(forSegment: index)
        file = try Self.openForWriting(folder.appendingPathComponent(name))
        do {
            shadow = try Self.openForWriting(folder.appendingPathComponent(RecordingJournal.shadowFileName(forSegment: index)))
        } catch {
            shadow = nil
            CaptureLog.logger.error("The kill-safe copy can't be written: \(error.description, privacy: .public)")
        }
        framesInSegment = 0
        journal.inProgress = name
        journal.inProgressStartedAt = segmentStart
        journal.updatedAt = Date()
        try journal.save(to: folder)
    }

    static func openForWriting(_ url: URL) throws(CaptureError) -> AVAudioFile {
        try? FileManager.default.removeItem(at: url)
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: sampleRate,
            AVNumberOfChannelsKey: 2,
            AVEncoderBitRateKey: 96_000,
        ]
        do {
            return try AVAudioFile(forWriting: url, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false)
        } catch {
            throw .encoderFailed(error.localizedDescription)
        }
    }

    private func closeFiles() {
        file?.close()
        file = nil
        shadow?.close()
        shadow = nil
        try? FileManager.default.removeItem(at: folder.appendingPathComponent(RecordingJournal.shadowFileName(forSegment: index)))
    }

    private func closeSegment() throws(CaptureError) {
        closeFiles()
        let partial = folder.appendingPathComponent(RecordingJournal.partialFileName(forSegment: index))
        let name = RecordingJournal.fileName(forSegment: index)
        do {
            try FileManager.default.moveItem(at: partial, to: folder.appendingPathComponent(name))
        } catch {
            throw .folderUnavailable(error.localizedDescription)
        }
        let duration = Double(framesInSegment) / Self.sampleRate
        let startedAt = segmentStart.addingTimeInterval(-duration)
        journal.segments.append(RecordingSegment(index: index, file: name, startedAt: startedAt, duration: duration))
        journal.inProgress = nil
        journal.inProgressStartedAt = nil
        journal.updatedAt = Date()
        index += 1
        framesInSegment = 0
        try journal.save(to: folder)
    }

    private var segmentStart: Date {
        sessionStartedAt.addingTimeInterval(Double(sessionFrames) / Self.sampleRate)
    }
}
