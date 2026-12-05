import AVFoundation
import CryptoKit
import DeckCore
import Foundation

struct AudioScanner: Sendable {
    static let extensions: Set<String> = ["m4a", "mp3", "wav", "caf", "aac", "aif", "aiff"]

    func layout(of folder: URL) throws(MeetingsError) -> AudioLayout {
        let journal = try? RecordingJournal.read(in: folder)
        let roles = journal?.channels.map { AudioRole(rawValue: $0) ?? .mixed }
        var groups: [Int: [(URL, AudioRole?)]] = [:]
        if let segments = journal?.segments, !segments.isEmpty {
            for segment in segments where !segment.file.contains(".partial") {
                let url = folder.appending(path: segment.file)
                guard FileManager.default.fileExists(atPath: url.path) else { continue }
                groups[segment.index, default: []].append((url, nil))
            }
        } else {
            let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
            let files = names
                .filter { Self.extensions.contains(($0 as NSString).pathExtension.lowercased()) && !$0.contains(".partial") }
                .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
            for (position, name) in files.enumerated() {
                let stem = (name as NSString).deletingPathExtension.lowercased()
                groups[Self.segmentIndex(stem) ?? position, default: []].append((folder.appending(path: name), Self.role(stem)))
            }
        }
        guard !groups.isEmpty else { throw .noAudio }
        var entries: [AudioEntry] = []
        var cursor = 0.0
        for index in groups.keys.sorted() {
            var longest = 0.0
            for (url, role) in groups[index] ?? [] {
                let (duration, channelCount) = try Self.inspect(url)
                guard duration > 0 else { continue }
                longest = max(longest, duration)
                entries.append(AudioEntry(
                    url: url,
                    channels: Self.channels(count: channelCount, role: role, journal: roles),
                    start: cursor,
                    duration: duration,
                    fingerprint: try Self.fingerprint(url)
                ))
            }
            cursor += longest
        }
        guard !entries.isEmpty else { throw .noAudio }
        return AudioLayout(entries: entries)
    }

    static func channels(count: Int, role: AudioRole?, journal: [AudioRole]?) -> [AudioRole] {
        if let journal, journal.count == count { return journal }
        if let role, role != .mixed { return Array(repeating: role, count: count) }
        if count == 2 { return [.mic, .system] }
        return Array(repeating: .mixed, count: max(1, count))
    }

    static func segmentIndex(_ stem: String) -> Int? {
        let runs = stem.split { !$0.isNumber }
        return runs.last.flatMap { Int($0) }
    }

    static func role(_ stem: String) -> AudioRole {
        if stem.contains("mic") || stem.contains("input") { return .mic }
        let systemWords = ["system", "sys", "tap", "output", "remote", "speaker"]
        if systemWords.contains(where: stem.contains) { return .system }
        return .mixed
    }

    static func inspect(_ url: URL) throws(MeetingsError) -> (Double, Int) {
        do {
            let file = try AVAudioFile(forReading: url)
            return (Double(file.length) / file.processingFormat.sampleRate, Int(file.processingFormat.channelCount))
        } catch {
            throw .audioUnreadable(url.lastPathComponent)
        }
    }

    static func fingerprint(_ url: URL) throws(MeetingsError) -> String {
        guard let handle = try? FileHandle(forReadingFrom: url) else { throw .audioUnreadable(url.lastPathComponent) }
        defer { try? handle.close() }
        var hasher = SHA256()
        while let chunk = try? handle.read(upToCount: 1 << 20), !chunk.isEmpty {
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
