import Foundation

struct TranscriptStep: Sendable {
    let transcriber: any TranscriptionProvider
    let audioLimit: Double?
    var check = CoverageCheck()

    func layout(of folder: URL) throws(MeetingsError) -> AudioLayout {
        try AudioScanner().layout(of: folder).limited(to: audioLimit)
    }

    func run(audioFolder: URL, hints: LanguageHints = LanguageHints()) async throws(MeetingsError) -> (TranscriptFile, StepReport) {
        let started = Date()
        let layout = try layout(of: audioFolder)
        let envelope = try LevelReader().envelope(of: layout)
        let gains = envelope?.gains() ?? [:]
        var report = StepReport(step: .transcript)
        let attempts = try await transcribe(layout, envelope: envelope, gains: gains, hints: hints, report: &report)
        let pieces = attempts.map { StitchedPiece(start: $0.plan.start, end: $0.plan.end, turns: $0.transcript.turns) }
        let stitched = TranscriptStitcher().stitch(pieces, envelope: envelope)
        guard !stitched.turns.isEmpty else { throw .emptyTranscript }
        let detector = MeDetector()
        let scores = envelope.map { detector.scores(stitched.turns, envelope: $0) } ?? [:]
        let me = detector.me(from: scores)
        let incomplete = attempts.compactMap(\.incomplete)
        let transcript = TranscriptBuilder.file(
            turns: stitched.turns,
            speakers: stitched.speakers,
            me: me,
            provider: transcriber.name,
            audioSeconds: layout.duration,
            pieces: pieces.count,
            incomplete: incomplete
        )
        report.seconds = Date().timeIntervalSince(started)
        report.audioSeconds = layout.duration
        report.pieces = pieces.count
        report.lines = transcript.lines.count
        report.words = transcript.lines.map { $0.words.isEmpty ? $0.text.split(separator: " ").count : $0.words.count }.reduce(0, +)
        report.speakers = transcript.speakers.count
        report.meIdentified = me != nil
        report.meScores = scores.values.sorted(by: >).map { ($0 * 100).rounded() / 100 }
        report.languages = transcript.languages
        report.incompletePieces = incomplete.isEmpty ? nil : incomplete
        for piece in incomplete {
            let detail = "\(Int(piece.start))-\(Int(piece.end)) s: \(piece.words) words in \(Int(piece.speechSeconds)) s of speech"
            MeetingsLog.logger.error("Transcript may be missing speech at \(detail, privacy: .public)")
        }
        return (transcript, report)
    }

    private func transcribe(
        _ layout: AudioLayout,
        envelope: LevelEnvelope?,
        gains: [AudioRole: Float],
        hints: LanguageHints,
        report: inout StepReport
    ) async throws(MeetingsError) -> [PieceAttempt] {
        let limits = transcriber.limits
        let mixer = AudioMixer(sampleRate: limits.sampleRate, bitRate: limits.bitRate)
        let scratch = FileManager.default.temporaryDirectory.appending(path: "DeckMeetings", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: scratch, withIntermediateDirectories: true)
        let runner = PieceRunner(transcriber: transcriber, check: check)
        let plans = PiecePlanner(limits: limits).ranges(for: layout.duration).enumerated().map { index, range in
            PiecePlan(
                index: index,
                start: range.start,
                end: range.end,
                baseKey: PieceKey.make(start: range.start, end: range.end, layout: layout, gains: gains, settings: transcriber.settingsKey),
                speechSeconds: envelope.map { check.speechSeconds(in: $0, from: range.start, to: range.end) }
            )
        }
        func audio(_ plan: PiecePlan) -> () throws(MeetingsError) -> URL {
            { () throws(MeetingsError) -> URL in
                let url = scratch.appending(path: "\(plan.baseKey).m4a")
                if !FileManager.default.fileExists(atPath: url.path) {
                    try mixer.export(layout, from: plan.start, to: plan.end, gains: gains, into: url)
                }
                return url
            }
        }
        func discardAudio(_ plan: PiecePlan) {
            try? FileManager.default.removeItem(at: scratch.appending(path: "\(plan.baseKey).m4a"))
        }

        var attempts: [PieceAttempt] = []
        for plan in plans {
            try Task.checkCancellation(or: .timedOut(.transcript))
            defer { discardAudio(plan) }
            attempts.append(try await runner.first(plan, languages: hints.meeting, audio: audio(plan)))
        }
        let detected = TranscriptBuilder.languages(attempts.filter { !$0.coverage.isThin }.flatMap(\.transcript.turns))
        let retryLanguages = hints.forRetry(detected: detected)
        for index in attempts.indices where attempts[index].coverage.isThin {
            try Task.checkCancellation(or: .timedOut(.transcript))
            let plan = attempts[index].plan
            defer { discardAudio(plan) }
            let words = attempts[index].coverage.words
            MeetingsLog.logger.notice(
                "Piece \(plan.index) looks thin (\(words) words in \(Int(plan.speechSeconds ?? 0)) s of speech); asking again"
            )
            attempts[index] = try await runner.retry(attempts[index], languages: retryLanguages, audio: audio(plan))
        }

        var usage = TranscriptionUsage.zero
        usage.cached = true
        for attempt in attempts { usage += attempt.usage }
        report.usage = usage
        report.cachedPieces = attempts.filter { $0.cachedHits > 0 && $0.requests == 0 }.count
        let retried = attempts.filter(\.retried).count
        report.retriedPieces = retried > 0 ? retried : nil
        let hinted = Set(attempts.flatMap(\.piece.languages))
        report.languageHint = hinted.isEmpty ? nil : hinted.sorted()
        return attempts
    }
}
