import DeckCore
@testable import DeckMeetings
import Foundation
import Testing

struct FileCompatibilityTests {
    @Test func olderRecordingJournalStillReads() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "deck-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let old = """
        {"channels":["mic","system"],"phase":"finished","sampleRate":48000,"segmentSeconds":60,"segments":[],
        "startedAt":"2026-12-07T08:31:22Z","updatedAt":"2026-12-07T09:03:31Z","version":1}
        """
        try Data(old.utf8).write(to: folder.appending(path: RecordingJournal.fileName))
        let journal = try RecordingJournal.read(in: folder)
        #expect(journal?.tracks == nil)
        #expect(journal?.phase == .finished)
    }

    @Test func recordingJournalKeepsTrackDiagnostics() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "deck-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        var journal = RecordingJournal(startedAt: Date(timeIntervalSince1970: 1_800_000_000), sampleRate: 48_000, segmentSeconds: 60)
        let change = RecordingRateChange(
            at: Date(timeIntervalSince1970: 1_800_000_010), sampleRate: 24_000, reason: "measured", measuredRate: 24_013
        )
        journal.tracks = [RecordingTrack(channel: "system", initialSampleRate: 48_000, rateChanges: [change], zeroFilledFrames: 7_200)]
        try journal.write(to: folder)
        let reread = try RecordingJournal.read(in: folder)
        #expect(reread?.tracks == journal.tracks)
    }

    @Test func olderTranscriptFileStillReads() throws {
        let old = """
        {"audioSeconds":1929.2,"created":"2026-12-07T09:05:00Z","languages":["sk"],"lines":[],"pieces":2,
        "provider":"gemini","speakers":[]}
        """
        let file = try JSONFiles.decoder().decode(TranscriptFile.self, from: Data(old.utf8))
        #expect(file.incompletePieces == nil)
        #expect(file.pieces == 2)
    }
}
