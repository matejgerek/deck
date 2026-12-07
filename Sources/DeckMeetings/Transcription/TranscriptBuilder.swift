import Foundation

enum TranscriptBuilder {
    static func file(
        turns: [PieceTurn],
        speakers: [String],
        me: String?,
        provider: String,
        audioSeconds: Double,
        pieces: Int,
        incomplete: [IncompletePiece] = []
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
            created: Date(),
            incompletePieces: incomplete.isEmpty ? nil : incomplete
        )
    }

    static func languages(_ lines: [TranscriptFileLine]) -> [String] {
        languages(weighted: lines.map { ($0.language, max(1, $0.words.count)) })
    }

    static func languages(_ turns: [PieceTurn]) -> [String] {
        languages(weighted: turns.map { ($0.language, max(1, $0.words.count)) })
    }

    private static func languages(weighted: [(code: String?, weight: Int)]) -> [String] {
        var counts: [String: Int] = [:]
        for (code, weight) in weighted {
            guard let language = code?.split(separator: "-").first.map(String.init), !language.isEmpty else { continue }
            counts[language, default: 0] += weight
        }
        let total = counts.values.reduce(0, +)
        return counts.filter { Double($0.value) >= Double(total) * 0.05 }.sorted { $0.value > $1.value }.map(\.key)
    }
}
