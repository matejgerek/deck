import Foundation

struct TranscriptStep: Sendable {
    let transcriber: any TranscriptionProvider
    let audioLimit: Double?
    var check = CoverageCheck()
    var queue = PieceQueue()
    var removeFillers: @Sendable () -> Bool = { true }

    func layout(of folder: URL) throws(MeetingsError) -> AudioLayout {
        try AudioScanner().layout(of: folder).limited(to: audioLimit)
    }

    func run(
        audioFolder: URL,
        hints: LanguageHints = LanguageHints(),
        vocabulary: TranscriptionVocabulary = TranscriptionVocabulary()
    ) async throws(MeetingsError) -> (TranscriptFile, StepReport) {
        let started = Date()
        let layout = try layout(of: audioFolder)
        let envelope = try LevelReader().envelope(of: layout)
        let gains = envelope?.gains() ?? [:]
        var report = StepReport(step: .transcript)
        let attempts = try await transcribe(
            layout, envelope: envelope, gains: gains, hints: hints, vocabulary: vocabulary, report: &report
        )
        let pieces = attempts.map { StitchedPiece(start: $0.plan.start, end: $0.plan.end, turns: $0.transcript.turns) }
        let stitcher = TranscriptStitcher()
        let stitched = stitcher.stitch(pieces, envelope: envelope)
        report.pieceTurns = pieces.map(\.turns.count).reduce(0, +)
        report.stitchedLines = stitched.turns.count
        var turns = stitched.turns
        if removeFillers() {
            let cleaned = FillerFilter().clean(turns)
            turns = stitcher.merged(cleaned.turns)
            report.fillersRemoved = cleaned.removed
        }
        guard !turns.isEmpty else { throw .emptyTranscript }
        let detector = MeDetector()
        let scores = envelope.map { detector.scores(turns, envelope: $0) } ?? [:]
        let me = detector.me(from: scores)
        let incomplete = attempts.compactMap(\.incomplete)
        let transcript = TranscriptBuilder.file(
            turns: turns,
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
        vocabulary: TranscriptionVocabulary,
        report: inout StepReport
    ) async throws(MeetingsError) -> [PieceAttempt] {
        let limits = transcriber.limits
        let scratch = FileManager.default.temporaryDirectory.appending(path: "DeckMeetings", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: scratch, withIntermediateDirectories: true)
        let audio = PieceAudio(
            layout: layout,
            gains: gains,
            mixer: AudioMixer(sampleRate: limits.sampleRate, bitRate: limits.bitRate),
            scratch: scratch
        )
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

        let meeting = hints.meeting
        var attempts = try await queue.map(plans) { plan async throws(MeetingsError) -> PieceAttempt in
            try Task.checkCancellation(or: .timedOut(.transcript))
            defer { audio.discard(plan) }
            return try await runner.first(plan, languages: meeting, vocabulary: vocabulary) { () throws(MeetingsError) -> URL in
                try audio.url(for: plan)
            }
        }
        let detected = TranscriptBuilder.languages(attempts.filter { !$0.coverage.isThin }.flatMap(\.transcript.turns))
        let retryLanguages = hints.forRetry(detected: detected)
        let thin = attempts.filter(\.coverage.isThin)
        let retried = try await queue.map(thin) { attempt async throws(MeetingsError) -> PieceAttempt in
            try Task.checkCancellation(or: .timedOut(.transcript))
            let plan = attempt.plan
            defer { audio.discard(plan) }
            let words = attempt.coverage.words
            MeetingsLog.logger.notice(
                "Piece \(plan.index) looks thin (\(words) words in \(Int(plan.speechSeconds ?? 0)) s of speech); asking again"
            )
            return try await runner.retry(attempt, languages: retryLanguages, vocabulary: vocabulary) { () throws(MeetingsError) -> URL in
                try audio.url(for: plan)
            }
        }
        for attempt in retried {
            guard let index = attempts.firstIndex(where: { $0.plan.index == attempt.plan.index }) else { continue }
            attempts[index] = attempt
        }

        var usage = TranscriptionUsage.zero
        usage.cached = true
        for attempt in attempts { usage += attempt.usage }
        report.usage = usage
        report.cachedPieces = attempts.filter { $0.cachedHits > 0 && $0.requests == 0 }.count
        let retriedCount = attempts.filter(\.retried).count
        report.retriedPieces = retriedCount > 0 ? retriedCount : nil
        let hinted = Set(attempts.flatMap(\.piece.languages))
        report.languageHint = hinted.isEmpty ? nil : hinted.sorted()
        report.vocabularyTerms = vocabulary.isEmpty ? nil : vocabulary.terms.count
        return attempts
    }
}
