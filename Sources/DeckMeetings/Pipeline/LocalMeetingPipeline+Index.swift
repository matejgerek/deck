import DeckCore
import Foundation

extension LocalMeetingPipeline {
    public func rebuildIndex() async throws {
        try rebuild(index())
        changed()
    }

    func rebuild(_ index: MeetingIndex) throws(MeetingsError) {
        try index.reset()
        for folder in library.folders() {
            try add(folder, to: index)
        }
        MeetingsLog.logger.notice("Rebuilt the meeting index from \(self.library.folders().count) folders")
    }

    func add(_ folder: MeetingFolder, to index: MeetingIndex) throws(MeetingsError) {
        guard let file = try? folder.readMeeting() else { return }
        try index.upsert(file, audioFolder: folder.audioFolder(for: file))
        let transcript = try? folder.readTranscript()
        let summary = try? folder.readSummary()
        if !file.recording {
            for step in PipelineStep.allCases {
                let done = step == .transcript ? transcript != nil : summary != nil
                try index.setJob(JobRow(meeting: file.id, step: step, status: done ? .done : .pending, attempts: 0, lastError: nil))
            }
        }
        if let transcript {
            let sentences = transcript.lines.flatMap { SentenceSplitter.sentences($0.text) }
            try index.replaceSearch(file.id, kind: "transcript", sentences: sentences)
        }
        if let summary {
            try index.replaceSuggestions(file.id, with: summary.suggestions)
            try index.replaceSearch(file.id, kind: "summary", sentences: summary.points + summary.suggestions.map(\.title))
        }
    }
}
