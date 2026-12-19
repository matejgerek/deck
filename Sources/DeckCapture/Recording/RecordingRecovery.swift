import AVFoundation
import DeckCore
import Foundation

enum RecordingRecovery {
    static func recover(in folder: URL) throws(CaptureError) -> RecordingJournal? {
        guard var journal = try RecordingJournal.load(from: folder) else { return nil }
        let manager = FileManager.default
        journal.segments.removeAll { !manager.fileExists(atPath: folder.appendingPathComponent($0.file).path) }
        guard journal.phase == .recording else { return journal }

        let names = (try? manager.contentsOfDirectory(atPath: folder.path)) ?? []
        let indices = Set(names.compactMap { name -> Int? in
            guard name.hasSuffix(".partial.m4a") || name.hasSuffix(".partial.aac") else { return nil }
            return Int(name.prefix { $0.isNumber })
        })
        let known = Set(journal.segments.map(\.index))
        for index in indices.union(finalizedIndices(in: folder).subtracting(known)).sorted() {
            let startedAt = journal.inProgressStartedAt
                ?? journal.segments.last.map { $0.startedAt.addingTimeInterval($0.duration) }
                ?? journal.startedAt
            if let duration = salvage(segment: index, in: folder), !known.contains(index) {
                let file = RecordingJournal.fileName(forSegment: index)
                journal.segments.append(RecordingSegment(index: index, file: file, startedAt: startedAt, duration: duration))
            }
        }
        journal.segments.sort { $0.index < $1.index }
        journal.inProgress = nil
        journal.inProgressStartedAt = nil
        journal.phase = .recovered
        journal.updatedAt = Date()
        try journal.save(to: folder)
        CaptureLog.logger.notice("Recovered a recording with \(journal.segments.count) segments")
        return journal
    }

    static func finalizedIndices(in folder: URL) -> Set<Int> {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return Set(names.compactMap { name in
            Int(name.prefix { $0.isNumber }).flatMap { RecordingJournal.fileName(forSegment: $0) == name ? $0 : nil }
        })
    }

    static func playableDuration(of url: URL) -> Double? {
        guard let file = try? AVAudioFile(forReading: url), file.fileFormat.sampleRate > 0 else { return nil }
        return Double(file.length) / file.fileFormat.sampleRate
    }

    private static func salvage(segment index: Int, in folder: URL) -> Double? {
        let manager = FileManager.default
        let partial = folder.appendingPathComponent(RecordingJournal.partialFileName(forSegment: index))
        let shadow = folder.appendingPathComponent(RecordingJournal.shadowFileName(forSegment: index))
        let destination = folder.appendingPathComponent(RecordingJournal.fileName(forSegment: index))
        defer {
            try? manager.removeItem(at: partial)
            try? manager.removeItem(at: shadow)
        }
        if manager.fileExists(atPath: destination.path) {
            return playableDuration(of: destination).flatMap { $0 > 0 ? $0 : nil }
        }
        if let duration = playableDuration(of: partial), duration > 0.5, (try? manager.moveItem(at: partial, to: destination)) != nil {
            return duration
        }
        guard let duration = playableDuration(of: shadow), duration > 0.5, transcode(shadow, to: destination) else { return nil }
        return playableDuration(of: destination) ?? duration
    }

    private static func transcode(_ source: URL, to destination: URL) -> Bool {
        let staging = destination.deletingPathExtension().appendingPathExtension("recovering.m4a")
        defer { try? FileManager.default.removeItem(at: staging) }
        guard
            let input = try? AVAudioFile(forReading: source),
            let output = try? SegmentWriter.openForWriting(staging),
            input.processingFormat == output.processingFormat,
            let buffer = AVAudioPCMBuffer(pcmFormat: input.processingFormat, frameCapacity: AVAudioFrameCount(SegmentWriter.chunkFrames))
        else { return false }
        while input.framePosition < input.length {
            guard (try? input.read(into: buffer)) != nil, buffer.frameLength > 0 else { break }
            guard (try? output.write(from: buffer)) != nil else { return false }
        }
        output.close()
        return (try? FileManager.default.moveItem(at: staging, to: destination)) != nil
    }
}
