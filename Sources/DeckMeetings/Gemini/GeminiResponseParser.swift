import Foundation

struct GeminiResponseParser: Sendable {
    func parse(_ body: Data, duration: Double) throws(MeetingsError) -> (turns: [PieceTurn], usage: GeminiUsage) {
        guard let root = try? JSONSerialization.jsonObject(with: body) as? [String: Any] else {
            throw .invalidResponse("not JSON")
        }
        return (try Self.turns(fromRoot: root, duration: duration), Self.usage(fromRoot: root))
    }

    func usage(_ body: Data) -> GeminiUsage {
        guard let root = try? JSONSerialization.jsonObject(with: body) as? [String: Any] else {
            return GeminiUsage(inputTokens: 0, outputTokens: 0)
        }
        return Self.usage(fromRoot: root)
    }

    func turns(_ body: Data, duration: Double) throws(MeetingsError) -> [PieceTurn] {
        guard let root = try? JSONSerialization.jsonObject(with: body) as? [String: Any] else {
            throw .invalidResponse("not JSON")
        }
        return try Self.turns(fromRoot: root, duration: duration)
    }

    private static func usage(fromRoot root: [String: Any]) -> GeminiUsage {
        guard let usage = root["usageMetadata"] as? [String: Any] else { return GeminiUsage(inputTokens: 0, outputTokens: 0) }
        let output = int(usage["candidatesTokenCount"]) + int(usage["thoughtsTokenCount"])
        return GeminiUsage(inputTokens: int(usage["promptTokenCount"]), outputTokens: output)
    }

    private static func turns(fromRoot root: [String: Any], duration: Double) throws(MeetingsError) -> [PieceTurn] {
        if let candidate = (root["candidates"] as? [[String: Any]])?.first,
           candidate["content"] == nil, candidate["finishReason"] as? String == "STOP" {
            return []
        }
        guard let candidate = (root["candidates"] as? [[String: Any]])?.first,
              let content = candidate["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]] else {
            let reason = ((root["promptFeedback"] as? [String: Any])?["blockReason"] as? String) ?? "no candidates"
            throw .invalidResponse(reason)
        }
        var turns: [PieceTurn] = []
        for part in parts {
            if let transcription = part["audioTranscription"] as? [String: Any] {
                turns += Self.turns(from: transcription, fallbackText: part["text"] as? String)
            }
        }
        if turns.isEmpty {
            let text = parts.compactMap { $0["text"] as? String }.joined(separator: "\n")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty {
                turns = [PieceTurn(speaker: "spk_1", start: 0, end: duration, text: text, language: nil, words: [])]
            }
        }
        return turns
    }

    private static func turns(from transcription: [String: Any], fallbackText: String?) -> [PieceTurn] {
        let speaker = (transcription["speakerLabel"] as? String) ?? (transcription["speaker"] as? String) ?? "spk_1"
        let language = transcription["languageCode"] as? String
        let rawWords = (transcription["words"] as? [[String: Any]]) ?? []
        var turns: [PieceTurn] = []
        var current: PieceTurn?
        for raw in rawWords {
            guard let text = (raw["word"] as? String) ?? (raw["text"] as? String) else { continue }
            let word = PieceWord(text: text, start: seconds(raw["startOffset"]) ?? 0, end: seconds(raw["endOffset"]) ?? 0)
            let wordSpeaker = (raw["speakerLabel"] as? String) ?? speaker
            if current?.speaker == wordSpeaker {
                current?.words.append(word)
                if let end = current?.end { current?.end = max(end, word.end) }
            } else {
                if let open = current { turns.append(open) }
                current = PieceTurn(speaker: wordSpeaker, start: word.start, end: word.end, text: "", language: language, words: [word])
            }
        }
        if let open = current { turns.append(open) }
        let text = (transcription["text"] as? String) ?? fallbackText ?? ""
        if turns.count == 1 {
            turns[0].text = text.isEmpty ? joined(turns[0].words) : text
        } else if turns.isEmpty {
            guard !text.isEmpty else { return [] }
            let start = seconds(transcription["startOffset"]) ?? 0
            let end = seconds(transcription["endOffset"]) ?? start
            turns = [PieceTurn(speaker: speaker, start: start, end: end, text: text, language: language, words: [])]
        } else {
            for index in turns.indices {
                turns[index].text = joined(turns[index].words)
            }
        }
        return turns.map { turn in
            var turn = turn
            turn.text = turn.text.trimmingCharacters(in: .whitespacesAndNewlines)
            return turn
        }
    }

    static func joined(_ words: [PieceWord]) -> String {
        words.map(\.text).joined(separator: " ")
    }

    static func seconds(_ value: Any?) -> Double? {
        switch value {
        case let number as NSNumber: return number.doubleValue
        case let text as String: return Double(text.trimmingCharacters(in: CharacterSet(charactersIn: "s ")))
        case let object as [String: Any]:
            let whole = (object["seconds"] as? NSNumber)?.doubleValue ?? Double((object["seconds"] as? String) ?? "") ?? 0
            let nanos = (object["nanos"] as? NSNumber)?.doubleValue ?? 0
            return whole + nanos / 1_000_000_000
        default: return nil
        }
    }

    static func int(_ value: Any?) -> Int {
        (value as? NSNumber)?.intValue ?? 0
    }
}
