import CryptoKit
import DeckCore
import Foundation

public enum PipelineProbe {
    public static func run(_ arguments: [String], apiKey: @escaping @Sendable () -> String?) async -> Int32 {
        let options = ProbeArguments(arguments)
        var report = PipelineProbeReport()
        do {
            report = try await probe(options, apiKey: apiKey)
        } catch {
            report.error = String(describing: error)
        }
        let encoder = JSONFiles.encoder()
        guard let data = try? encoder.encode(report) else { return 1 }
        FileHandle.standardOutput.write(data + Data("\n".utf8))
        return report.error == nil && report.steps.allSatisfy { $0.error == nil } ? 0 : 1
    }

    private static func probe(_ options: ProbeArguments, apiKey: @escaping @Sendable () -> String?) async throws -> PipelineProbeReport {
        guard let folder = options.folder else {
            throw MeetingsError.storage("usage: --probe pipeline <meeting folder> [--excerpt s] [--step transcript|summary]")
        }
        let cache = options.cache ?? defaultCache()
        let (library, id) = try prepare(folder, options: options, cache: cache)
        let ledger = SpendLedger(url: cache.appending(path: "spend.json"), capUSD: options.budget)
        let needsKey = options.step != .summary
        let transcriber = GeminiTranscriber(
            apiKey: { needsKey ? apiKey() : nil },
            cache: ResponseCache(directory: cache.appending(path: "transcription", directoryHint: .isDirectory)),
            ledger: ledger,
            languageCodes: options.languages
        )
        let extractor = options.model.map { ClaudeExtractor(model: $0, ledger: ledger) } ?? ClaudeExtractor(ledger: ledger)
        let pipeline = LocalMeetingPipeline(
            library: library,
            transcriber: transcriber,
            extractor: extractor,
            userName: { options.userName },
            removeFillers: { !options.keepFillers },
            timeouts: PipelineTimeouts(),
            audioLimit: options.excerpt,
            ledger: ledger
        )
        var report = PipelineProbeReport(health: await pipeline.health)
        report.meeting = id.rawValue
        report.transcriber = transcriber.settingsKey
        report.extractor = extractor.name
        report.excerptSeconds = options.excerpt
        let meetingFolder = library.folder(id)
        if options.rebuild {
            try await pipeline.rebuildIndex()
        }
        if let text = options.search {
            let hits = try await pipeline.search(text)
            report.searchHits = hits.count
            report.searchMeetings = Set(hits.map(\.meeting.id)).count
            report.meetingsInIndex = try await pipeline.meetings().count
            return report
        }
        if let step = options.step {
            meetingFolder.remove(step)
            _ = try await pipeline.index()
            _ = await pipeline.run(step, of: id)
        } else {
            await pipeline.process(id)
        }
        report.steps = await pipeline.reports[id] ?? []
        let transcript = report.steps.first { $0.step == .transcript }
        report.audioSeconds = transcript?.audioSeconds ?? (try? meetingFolder.readTranscript())?.flatMap { $0 }?.audioSeconds
        report.transcriptSeconds = transcript?.seconds
        report.summarySeconds = report.steps.first { $0.step == .summary }?.seconds
        if let usage = transcript?.usage, let audio = transcript?.audioSeconds, audio > 0 {
            report.costUSD = usage.costUSD
            report.costPerAudioHourUSD = usage.costUSD / audio * 3_600
            report.transcriptToAudioRatio = (transcript?.seconds ?? 0) / audio
        }
        report.spentTotalUSD = await ledger.totalUSD
        report.state = (try? await pipeline.meeting(id)).map { String(describing: $0.meeting.state) }
        return report
    }

    private static func prepare(_ folder: URL, options: ProbeArguments, cache: URL) throws -> (MeetingLibrary, MeetingID) {
        let existing = MeetingFolder(url: folder)
        if folder.deletingLastPathComponent().lastPathComponent == "Meetings", try existing.readMeeting() != nil {
            let base = folder.deletingLastPathComponent().deletingLastPathComponent()
            return (MeetingLibrary(base: base), MeetingID(folder.lastPathComponent))
        }
        let library = MeetingLibrary(base: options.base ?? cache.appending(path: "probe", directoryHint: .isDirectory))
        let digest = SHA256.hash(data: Data(folder.standardizedFileURL.path.utf8)).prefix(4).map { String(format: "%02x", $0) }.joined()
        let suffix = options.excerpt.map { "-excerpt\(Int($0))" } ?? ""
        let id = MeetingID("probe-\(digest)\(suffix)")
        let target = library.folder(id)
        if var existing = try target.readMeeting() {
            existing.title = options.title ?? existing.title
            existing.people = options.people.isEmpty ? existing.people : options.people
            try target.write(existing)
        } else {
            let modified = (try? folder.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? Date()
            try target.write(MeetingFile(
                id: id, title: options.title ?? folder.lastPathComponent, start: modified, event: nil, people: options.people,
                languages: [], durationSeconds: nil, audioFolder: folder.path, recording: false, created: Date()
            ))
        }
        return (library, id)
    }

    private static func defaultCache() -> URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Library/Caches/com.matejgerek.deck.dev/Pipeline", directoryHint: .isDirectory)
    }
}
