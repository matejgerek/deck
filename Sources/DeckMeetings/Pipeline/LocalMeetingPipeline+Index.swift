import DeckCore
import Foundation
import GRDB

extension LocalMeetingPipeline {
    public func rebuildIndex() async throws {
        try rebuild(index())
        changed()
    }

    private struct TranscriptTextOnly: Decodable {
        struct Line: Decodable {
            var text: String
        }
        var lines: [Line]
    }

    func rebuild(_ index: MeetingIndex) throws(MeetingsError) {
        let folders = library.folders()
        let entries = folders.compactMap(Self.loadIndexEntry)
        try index.writeBatch { db in
            try db.execute(sql: "DELETE FROM search; DELETE FROM suggestion; DELETE FROM job; DELETE FROM meeting;")
            for entry in entries {
                try Self.insert(entry, in: db)
            }
        }
        MeetingsLog.logger.notice("Rebuilt the meeting index from \(folders.count) folders")
    }

    func add(_ folder: MeetingFolder, to index: MeetingIndex) throws(MeetingsError) {
        guard let entry = Self.loadIndexEntry(folder) else { return }
        try index.writeBatch { db in
            let id = entry.file.id.rawValue
            try db.execute(sql: "DELETE FROM search WHERE meeting = ?", arguments: [id])
            try db.execute(sql: "DELETE FROM suggestion WHERE meeting = ?", arguments: [id])
            try Self.insert(entry, in: db)
        }
    }

    private static func loadIndexEntry(_ folder: MeetingFolder) -> (
        file: MeetingFile,
        audioFolder: URL,
        transcriptSentences: [String]?,
        summary: SummaryFile?
    )? {
        guard let file = try? folder.readMeeting() else { return nil }
        let transcript = try? JSONFiles.read(TranscriptTextOnly.self, from: folder.transcriptURL)
        let summary = try? folder.readSummary()
        let sentences = transcript.map { $0.lines.flatMap { SentenceSplitter.sentences($0.text) } }
        return (file, folder.audioFolder(for: file), sentences, summary)
    }

    private static func insert(
        _ entry: (file: MeetingFile, audioFolder: URL, transcriptSentences: [String]?, summary: SummaryFile?),
        in db: Database
    ) throws {
        let file = entry.file
        try MeetingIndex.upsert(file, audioFolder: entry.audioFolder, in: db)
        if !file.recording {
            for step in PipelineStep.allCases {
                let done = step == .transcript ? entry.transcriptSentences != nil : entry.summary != nil
                try MeetingIndex.setJob(
                    JobRow(meeting: file.id, step: step, status: done ? .done : .pending, attempts: 0, lastError: nil),
                    in: db
                )
            }
        }
        if let sentences = entry.transcriptSentences {
            try MeetingIndex.insertSearch(file.id, kind: "transcript", sentences: sentences, in: db)
        }
        if let summary = entry.summary {
            try MeetingIndex.insertSuggestions(file.id, summary.suggestions, in: db)
            try MeetingIndex.insertSearch(file.id, kind: "summary", sentences: summary.points + summary.suggestions.map(\.title), in: db)
        }
    }

    func cachedTranscript(for id: MeetingID, in folder: MeetingFolder) throws(MeetingsError) -> Transcript? {
        let url = folder.transcriptURL
        let modified = (try? FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate]) as? Date
        guard let modified else {
            transcriptCache[id] = nil
            return nil
        }
        if let hit = transcriptCache[id], hit.modified == modified { return hit.transcript }
        guard let decoded = try folder.readTranscript()?.transcript else {
            transcriptCache[id] = nil
            return nil
        }
        if transcriptCache.count >= 16 { transcriptCache.removeAll(keepingCapacity: true) }
        transcriptCache[id] = (modified, decoded)
        return decoded
    }

    func cachedSummary(for id: MeetingID, in folder: MeetingFolder) throws(MeetingsError) -> SummaryFile? {
        let url = folder.summaryURL
        let modified = (try? FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate]) as? Date
        guard let modified else {
            summaryCache[id] = nil
            return nil
        }
        if let hit = summaryCache[id], hit.modified == modified { return hit.summary }
        guard let decoded = try folder.readSummary() else {
            summaryCache[id] = nil
            return nil
        }
        if summaryCache.count >= 32 { summaryCache.removeAll(keepingCapacity: true) }
        summaryCache[id] = (modified, decoded)
        return decoded
    }
}
