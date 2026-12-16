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
                text: turn.text
            )
        }
        return TranscriptFile(
            speakers: speakers.enumerated().map { position, label in
                TranscriptFileSpeaker(label: label, name: label == me ? "Me" : "Speaker \(position + 1)", isMe: label == me)
            },
            lines: lines,
            provider: provider,
            audioSeconds: audioSeconds,
            pieces: pieces,
            created: Date(),
            incompletePieces: incomplete.isEmpty ? nil : incomplete
        )
    }
}
