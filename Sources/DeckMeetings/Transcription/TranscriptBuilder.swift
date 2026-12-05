import Foundation

enum TranscriptBuilder {
    static func file(
        turns: [PieceTurn],
        speakers: [String],
        me: String?,
        provider: String,
        audioSeconds: Double,
        pieces: Int
    ) -> TranscriptFile {
        let lines = turns.map { turn in
            TranscriptFileLine(
                speaker: turn.speaker,
                start: turn.start,
                end: turn.end,
                text: turn.text,
                language: turn.language,
                words: turn.words.map { TranscriptFileWord(text: $0.text, start: $0.start, end: $0.end) }
            )
        }
        return TranscriptFile(
            speakers: speakers.enumerated().map { position, label in
                TranscriptFileSpeaker(label: label, name: label == me ? "Me" : "Speaker \(position + 1)", isMe: label == me)
            },
            lines: lines,
            languages: languages(lines),
            provider: provider,
            audioSeconds: audioSeconds,
            pieces: pieces,
            created: Date()
        )
    }

    static func languages(_ lines: [TranscriptFileLine]) -> [String] {
        var counts: [String: Int] = [:]
        for line in lines {
            guard let language = line.language?.split(separator: "-").first.map(String.init), !language.isEmpty else { continue }
            counts[language, default: 0] += max(1, line.words.count)
        }
        let total = counts.values.reduce(0, +)
        return counts.filter { Double($0.value) >= Double(total) * 0.05 }.sorted { $0.value > $1.value }.map(\.key)
    }
}
