import DeckCore
import Foundation

struct MeetingFolder: Hashable, Sendable {
    let url: URL

    var meetingURL: URL { url.appending(path: "meeting.json") }
    var transcriptURL: URL { url.appending(path: "transcript.json") }
    var summaryURL: URL { url.appending(path: "summary.json") }

    func readMeeting() throws(MeetingsError) -> MeetingFile? {
        try JSONFiles.read(MeetingFile.self, from: meetingURL)
    }

    func readTranscript() throws(MeetingsError) -> TranscriptFile? {
        try JSONFiles.read(TranscriptFile.self, from: transcriptURL)
    }

    func readSummary() throws(MeetingsError) -> SummaryFile? {
        try JSONFiles.read(SummaryFile.self, from: summaryURL)
    }

    func write(_ meeting: MeetingFile) throws(MeetingsError) {
        try JSONFiles.write(meeting, to: meetingURL)
    }

    func write(_ transcript: TranscriptFile) throws(MeetingsError) {
        try JSONFiles.write(transcript, to: transcriptURL)
    }

    func write(_ summary: SummaryFile) throws(MeetingsError) {
        try JSONFiles.write(summary, to: summaryURL)
    }

    func remove(_ step: PipelineStep) {
        let target = step == .transcript ? transcriptURL : summaryURL
        try? FileManager.default.removeItem(at: target)
    }

    func audioFolder(for meeting: MeetingFile) -> URL {
        guard let path = meeting.audioFolder, !path.isEmpty else { return url }
        return URL(fileURLWithPath: path, isDirectory: true)
    }
}
