import Foundation

struct GeminiTranscriber: TranscriptionProvider {
    var model = "gemini-transcribe-1"
    var endpoint = URL(string: "https://generativelanguage.googleapis.com/v1beta/models")
    var apiKey: @Sendable () -> String?
    var cache: ResponseCache?
    var ledger: SpendLedger?
    var wordTimestamps = true
    var requestTimeout: TimeInterval = 900
    var firstRetryDelay: Double = 5
    var maximumRetryDelay: Double = 90
    var pricing = GeminiPricing()
    var session: URLSession = .shared

    var name: String { model }

    var isReady: Bool { apiKey()?.isEmpty == false }

    var limits: TranscriptionLimits {
        TranscriptionLimits(
            pieceSeconds: 600,
            maximumPieceSeconds: 720,
            overlapSeconds: 30,
            maximumRequestBytes: 70_000_000,
            sampleRate: 16_000,
            bitRate: 32_000
        )
    }

    var settingsKey: String {
        settingsKey(vocabulary: TranscriptionVocabulary())
    }

    func settingsKey(vocabulary: TranscriptionVocabulary = TranscriptionVocabulary()) -> String {
        let base = "\(model)|diarization|words=\(wordTimestamps)"
        return vocabulary.isEmpty ? base : "\(base)|vocabulary=\(vocabulary.keyText)"
    }

    func cached(_ piece: TranscriptionPiece) async -> PieceTranscript? {
        guard let stored = cache?.load(piece.key) else { return nil }
        let body = Data(stored.body.utf8)
        guard let (turns, usage) = try? GeminiResponseParser().parse(body, duration: piece.duration) else { return nil }
        return PieceTranscript(turns: turns, usage: TranscriptionUsage(
            audioSeconds: piece.duration,
            inputTokens: usage.inputTokens,
            outputTokens: usage.outputTokens,
            costUSD: pricing.cost(inputTokens: usage.inputTokens, outputTokens: usage.outputTokens),
            requestSeconds: stored.requestSeconds,
            cached: true
        ))
    }

    func transcribe(_ piece: TranscriptionPiece, audio: URL) async throws(MeetingsError) -> PieceTranscript {
        guard let key = apiKey(), !key.isEmpty else { throw .missingAPIKey }
        guard let data = try? Data(contentsOf: audio) else { throw .audioUnreadable(audio.lastPathComponent) }
        guard data.count * 4 / 3 < limits.maximumRequestBytes else { throw .audioExportFailed("piece too large") }
        let estimate = pricing.estimate(audioSeconds: piece.duration, outputTokensPerMinute: await ledger?.outputTokensPerMinute())
        let reservation = try await ledger?.reserve(estimateUSD: estimate)
        let body: Data
        let started = Date()
        do throws(MeetingsError) {
            let request = try makeRequest(audio: data, key: key, vocabulary: piece.vocabulary)
            body = try await send(request, attempts: 3)
        } catch {
            if let reservation { await ledger?.release(reservation) }
            throw error
        }
        let elapsed = Date().timeIntervalSince(started)
        let parser = GeminiResponseParser()
        let parsed = try? parser.parse(body, duration: piece.duration)
        let usage = parsed?.usage ?? parser.usage(body)
        let cost = pricing.cost(inputTokens: usage.inputTokens, outputTokens: usage.outputTokens)
        let previousWords = cache?.load(piece.key)
            .flatMap { try? parser.turns(Data($0.body.utf8), duration: piece.duration) }
            .map { $0.reduce(0) { $0 + max($1.words.count, $1.text.split(separator: " ").count) } } ?? -1
        let newWords = parsed?.turns.reduce(0) { $0 + max($1.words.count, $1.text.split(separator: " ").count) }
        if let newWords, newWords >= previousWords {
            cache?.save(CachedResponse(
                model: model,
                settings: settingsKey(vocabulary: piece.vocabulary),
                audioSeconds: piece.duration,
                requestSeconds: elapsed,
                created: Date(),
                body: String(bytes: body, encoding: .utf8) ?? ""
            ), for: piece.key)
        }
        await ledger?.record(SpendEntry(
            date: Date(),
            key: piece.key,
            model: model,
            audioSeconds: piece.duration,
            estimateUSD: estimate,
            costUSD: cost,
            inputTokens: usage.inputTokens,
            outputTokens: usage.outputTokens,
            meeting: SpendContext.meeting,
            step: .transcript,
            provider: .gemini,
            basis: .pricedFromTokens
        ), releasing: reservation)
        let seconds = String(format: "%.0f", piece.duration)
        MeetingsLog.logger.notice("Transcribed piece \(piece.index) (\(seconds, privacy: .public) s) in \(Int(elapsed)) s")
        let turns: [PieceTurn] = if let parsed { parsed.turns } else { try parser.turns(body, duration: piece.duration) }
        return PieceTranscript(turns: turns, usage: TranscriptionUsage(
            audioSeconds: piece.duration,
            inputTokens: usage.inputTokens,
            outputTokens: usage.outputTokens,
            costUSD: cost,
            requestSeconds: elapsed,
            cached: false
        ))
    }

    private func makeRequest(
        audio: Data,
        key: String,
        vocabulary: TranscriptionVocabulary
    ) throws(MeetingsError) -> URLRequest {
        guard let url = endpoint?.appending(path: "\(model):generateContent") else { throw .invalidResponse("endpoint") }
        var config: [String: Any] = ["diarization": true]
        if wordTimestamps { config["wordTimestamp"] = true }
        if !vocabulary.isEmpty { config["customVocabulary"] = vocabulary.terms }
        let payload: [String: Any] = [
            "contents": [["role": "user", "parts": [["inlineData": ["mimeType": "audio/m4a", "data": audio.base64EncodedString()]]]]],
            "generationConfig": ["audioTranscriptionConfig": config],
        ]
        var request = URLRequest(url: url, timeoutInterval: requestTimeout)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(key, forHTTPHeaderField: "x-goog-api-key")
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        } catch {
            throw .invalidResponse("request body")
        }
        return request
    }

    private func send(_ request: URLRequest, attempts: Int) async throws(MeetingsError) -> Data {
        var remaining = attempts
        while true {
            let backoff = firstRetryDelay * pow(2, Double(attempts - remaining))
            remaining -= 1
            let data: Data
            let response: URLResponse
            do {
                (data, response) = try await session.data(for: request)
            } catch is CancellationError {
                throw .timedOut(.transcript)
            } catch {
                if Task.isCancelled { throw .timedOut(.transcript) }
                guard remaining > 0 else {
                    throw .requestFailed(status: 0, message: (error as NSError).localizedDescription)
                }
                try await pause(seconds: backoff)
                continue
            }
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if status == 200 { return data }
            let failure = GeminiError(data)
            MeetingsLog.logger.error("Gemini answered \(status): \(failure.summary, privacy: .public)")
            let delay = failure.retryDelay ?? retryAfter(response) ?? backoff
            guard remaining > 0, [429, 500, 502, 503, 504].contains(status), delay <= maximumRetryDelay else {
                throw .requestFailed(status: status, message: failure.summary)
            }
            try await pause(seconds: delay + 1)
        }
    }

    private func retryAfter(_ response: URLResponse) -> Double? {
        let header = (response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Retry-After")
        return header.flatMap(Int.init).map { Double(max(0, $0)) }
    }

    private func pause(seconds: Double) async throws(MeetingsError) {
        do {
            try await Task.sleep(for: .seconds(seconds))
        } catch {
            throw .timedOut(.transcript)
        }
    }
}
