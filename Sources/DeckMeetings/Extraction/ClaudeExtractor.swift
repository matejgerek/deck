import Foundation

struct ClaudeExtractor: Extractor {
    var executable: URL?
    var model = "sonnet"
    var runner = ProcessRunner()
    var ledger: SpendLedger?

    var name: String { "claude \(model)" }

    var isReady: Bool { (executable ?? Self.locate()) != nil }

    func extract(_ input: ExtractionInput) async throws(MeetingsError) -> Extraction {
        guard let claude = executable ?? Self.locate() else { throw .claudeNotFound }
        let arguments = [
            "-p", "--output-format", "json",
            "--json-schema", ExtractionPrompt.schema,
            "--model", model,
            "--tools", "",
            "--no-session-persistence",
            "--disable-slash-commands",
            "--setting-sources", "",
            "--system-prompt", ExtractionPrompt.system,
            ExtractionPrompt.instructions(input),
        ]
        let text = TranscriptRenderer.render(input.transcript)
        let estimateUSD = max(0.01, Double(text.utf8.count) / 4_000_000.0 * 3.0)
        let reservation = try await ledger?.reserve(estimateUSD: estimateUSD)
        let result: ProcessResult
        do throws(MeetingsError) {
            result = try await runner.run(
                claude,
                arguments: arguments,
                input: Data(text.utf8),
                directory: FileManager.default.temporaryDirectory
            )
        } catch {
            if let reservation { await ledger?.release(reservation) }
            throw error
        }
        await recordSpend(result.output, releasing: reservation)
        guard result.status == 0 else {
            let detail = String(bytes: result.error.prefix(300), encoding: .utf8) ?? ""
            throw .extractorFailed("claude exited with \(result.status): \(detail)")
        }
        return try Self.decode(result.output)
    }

    private func recordSpend(_ output: Data, releasing reservation: UUID?) async {
        guard let ledger else { return }
        guard let usage = ClaudeUsage.parse(output) else {
            if let reservation { await ledger.release(reservation) }
            return
        }
        await ledger.record(SpendEntry(
            date: Date(),
            key: "summary",
            model: usage.model ?? model,
            audioSeconds: 0,
            costUSD: usage.costUSD,
            inputTokens: usage.inputTokens,
            outputTokens: usage.outputTokens,
            meeting: SpendContext.meeting,
            step: .summary,
            provider: .claude,
            basis: .reportedAPIEquivalent
        ), releasing: reservation)
    }

    static func decode(_ output: Data) throws(MeetingsError) -> Extraction {
        guard let root = (try? JSONSerialization.jsonObject(with: output)) as? [String: Any] else {
            throw .extractorFailed("claude did not answer with JSON")
        }
        if (root["is_error"] as? Bool) == true {
            throw .extractorFailed("claude reported an error: \(root["subtype"] as? String ?? "unknown")")
        }
        var payload: Data?
        if let structured = root["structured_output"], JSONSerialization.isValidJSONObject(structured) {
            payload = try? JSONSerialization.data(withJSONObject: structured)
        } else if let result = root["result"] as? String {
            payload = Data(result.utf8)
        }
        guard let payload, let extraction = try? JSONDecoder().decode(Extraction.self, from: payload) else {
            throw .extractorFailed("claude answered without the expected fields")
        }
        return extraction
    }

    static func locate() -> URL? {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let path = ProcessInfo.processInfo.environment["PATH"]?.split(separator: ":").map(String.init) ?? []
        let folders = ["\(home)/.local/bin", "\(home)/.claude/local", "/opt/homebrew/bin", "/usr/local/bin"] + path
        return folders.lazy
            .map { URL(fileURLWithPath: $0).appending(path: "claude") }
            .first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }
}
