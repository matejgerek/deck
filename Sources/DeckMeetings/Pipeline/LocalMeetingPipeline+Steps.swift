import DeckCore
import Foundation

extension LocalMeetingPipeline {
    func perform(_ step: PipelineStep, of meeting: MeetingID) async -> Bool {
        let folder = library.folder(meeting)
        let attempts = ((try? index().jobs(meeting)) ?? []).first { $0.step == step }?.attempts ?? 0
        let started = ContinuousClock.now
        let spentBefore = await spent(on: step, of: meeting)
        do {
            let report: StepReport
            guard let file = try folder.readMeeting() else { throw MeetingsError.meetingNotFound(meeting) }
            try index().upsert(file, audioFolder: folder.audioFolder(for: file))
            try index().setJob(JobRow(meeting: meeting, step: step, status: .running, attempts: attempts + 1, lastError: nil))
            changed()
            let seconds = timeouts.seconds(for: step, audioSeconds: file.durationSeconds ?? 3_600)
            switch step {
            case .transcript:
                let audio = folder.audioFolder(for: file)
                let transcriptStep = transcriptStep
                let hints = LanguageHints(meeting: file.languages, recent: recentLanguages(excluding: meeting))
                let vocabulary = TranscriptionVocabulary(people: file.people, userName: summaryStep.userName(), title: file.title)
                let (transcript, stepReport) = try await Deadline.run(seconds: seconds, step: step) {
                    try await transcriptStep.run(audioFolder: audio, hints: hints, vocabulary: vocabulary)
                }
                guard !deleted.contains(meeting) else { return false }
                try saveTranscript(transcript, of: meeting)
                report = stepReport
            case .summary:
                guard let transcript = try folder.readTranscript() else { throw MeetingsError.missingTranscript }
                let previous = try folder.readSummary()
                let summaryStep = summaryStep
                let (summary, named, stepReport) = try await Deadline.run(seconds: seconds, step: step) {
                    try await summaryStep.run(meeting: file, transcript: transcript, previous: previous)
                }
                guard !deleted.contains(meeting) else { return false }
                try saveSummary(summary, transcript: named, of: meeting)
                report = stepReport
            }
            guard !deleted.contains(meeting) else { return false }
            try index().setJob(JobRow(meeting: meeting, step: step, status: .done, attempts: attempts + 1, lastError: nil))
            var finished = report
            finished.attempt = attempts + 1
            finished.costUSD = await spent(on: step, of: meeting, since: spentBefore)
            record(finished, for: meeting)
            changed()
            return true
        } catch {
            guard !deleted.contains(meeting) else { return false }
            var report = StepReport(step: step)
            report.seconds = (ContinuousClock.now - started) / .seconds(1)
            report.attempt = attempts + 1
            report.costUSD = await spent(on: step, of: meeting, since: spentBefore)
            fail(MeetingsError.wrap(error), report: report, of: meeting)
            return false
        }
    }

    private func fail(_ failure: MeetingsError, report: StepReport, of meeting: MeetingID) {
        let step = report.step
        let attempts = report.attempt ?? 1
        let retry = attempts < maximumAttempts && Self.isTransient(failure)
            ? Date().addingTimeInterval(120 * pow(2, Double(attempts - 1))) : nil
        try? index().setJob(JobRow(
            meeting: meeting, step: step, status: .failed, attempts: attempts, lastError: failure.reason, nextRetry: retry
        ))
        var report = report
        report.error = String(describing: failure)
        report.errorCode = failure.code
        report.willRetry = retry != nil
        if case let .requestFailed(status, _) = failure { report.httpStatus = status }
        record(report, for: meeting)
        MeetingsLog.logger.error(
            "\(step.rawValue, privacy: .public) failed for \(meeting.rawValue, privacy: .public): \(failure.reason, privacy: .public)"
        )
        changed()
        if retry != nil { scheduleWake() }
    }

    private func saveTranscript(_ transcript: TranscriptFile, of meeting: MeetingID) throws(MeetingsError) {
        let folder = library.folder(meeting)
        try folder.write(transcript)
        guard var file = try folder.readMeeting() else { throw .meetingNotFound(meeting) }
        file.durationSeconds = transcript.audioSeconds
        if !transcript.languages.isEmpty { file.languages = transcript.languages }
        try folder.write(file)
        try index().upsert(file, audioFolder: folder.audioFolder(for: file))
        try index().replaceSearch(meeting, kind: "transcript", sentences: transcript.lines.flatMap { SentenceSplitter.sentences($0.text) })
    }

    private func saveSummary(_ summary: SummaryFile, transcript: TranscriptFile, of meeting: MeetingID) throws(MeetingsError) {
        let folder = library.folder(meeting)
        try folder.write(summary)
        try folder.write(transcript)
        guard var file = try folder.readMeeting() else { throw .meetingNotFound(meeting) }
        let names = transcript.speakers.map(\.name).filter { !$0.hasPrefix("Speaker ") }
        for name in names where !file.people.contains(where: { $0.localizedCaseInsensitiveContains(name) }) {
            file.people.append(name)
        }
        if file.languages.isEmpty { file.languages = transcript.languages }
        try folder.write(file)
        try index().upsert(file, audioFolder: folder.audioFolder(for: file))
        try index().replaceSuggestions(meeting, with: summary.suggestions)
        try index().replaceSearch(meeting, kind: "summary", sentences: summary.points + summary.suggestions.map(\.title))
    }

    private func recentLanguages(excluding meeting: MeetingID) -> [String] {
        LanguageHints.recent(from: (try? index().meetings()) ?? [], excluding: meeting)
    }

    static func isTransient(_ error: MeetingsError) -> Bool {
        switch error {
        case .requestFailed(let status, _): status == 0 || status == 429 || status >= 500
        case .timedOut, .extractorFailed, .invalidResponse: true
        default: false
        }
    }
}
