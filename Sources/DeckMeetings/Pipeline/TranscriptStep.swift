import Foundation

struct TranscriptStep: Sendable {
    let transcriber: any TranscriptionProvider
    let audioLimit: Double?

    func layout(of folder: URL) throws(MeetingsError) -> AudioLayout {
        try AudioScanner().layout(of: folder).limited(to: audioLimit)
    }

    func run(audioFolder: URL) async throws(MeetingsError) -> (TranscriptFile, StepReport) {
        let started = Date()
        let layout = try layout(of: audioFolder)
        let envelope = try LevelReader().envelope(of: layout)
        let gains = envelope?.gains() ?? [:]
        var report = StepReport(step: .transcript)
        let pieces = try await transcribe(layout, gains: gains, report: &report)
        let stitched = TranscriptStitcher().stitch(pieces)
        guard !stitched.turns.isEmpty else { throw .emptyTranscript }
        let detector = MeDetector()
        let scores = envelope.map { detector.scores(stitched.turns, envelope: $0) } ?? [:]
        let me = detector.me(from: scores)
        let transcript = TranscriptBuilder.file(
            turns: stitched.turns,
            speakers: stitched.speakers,
            me: me,
            provider: transcriber.name,
            audioSeconds: layout.duration,
            pieces: pieces.count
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
        return (transcript, report)
    }

    private func transcribe(
        _ layout: AudioLayout,
        gains: [AudioRole: Float],
        report: inout StepReport
    ) async throws(MeetingsError) -> [StitchedPiece] {
        let limits = transcriber.limits
        let mixer = AudioMixer(sampleRate: limits.sampleRate, bitRate: limits.bitRate)
        let scratch = FileManager.default.temporaryDirectory.appending(path: "DeckMeetings", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: scratch, withIntermediateDirectories: true)
        var pieces: [StitchedPiece] = []
        var usage = TranscriptionUsage.zero
        usage.cached = true
        var cachedPieces = 0
        for (index, range) in PiecePlanner(limits: limits).ranges(for: layout.duration).enumerated() {
            try Task.checkCancellation(or: .timedOut(.transcript))
            let key = PieceKey.make(start: range.start, end: range.end, layout: layout, gains: gains, settings: transcriber.settingsKey)
            let piece = TranscriptionPiece(index: index, start: range.start, end: range.end, key: key)
            let result: PieceTranscript
            if let cached = await transcriber.cached(piece) {
                result = cached
                cachedPieces += 1
            } else {
                let url = scratch.appending(path: "\(key).m4a")
                defer { try? FileManager.default.removeItem(at: url) }
                try mixer.export(layout, from: range.start, to: range.end, gains: gains, into: url)
                result = try await transcriber.transcribe(piece, audio: url)
            }
            pieces.append(StitchedPiece(start: range.start, end: range.end, turns: result.turns))
            usage = usage + result.usage
        }
        report.usage = usage
        report.cachedPieces = cachedPieces
        return pieces
    }
}
