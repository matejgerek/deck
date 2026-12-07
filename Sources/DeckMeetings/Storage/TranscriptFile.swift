import DeckCore
import Foundation

struct TranscriptFile: Codable, Hashable, Sendable {
    var speakers: [TranscriptFileSpeaker]
    var lines: [TranscriptFileLine]
    var languages: [String]
    var provider: String
    var audioSeconds: Double
    var pieces: Int
    var created: Date
    var incompletePieces: [IncompletePiece]?

    var transcript: Transcript {
        let byLabel = Dictionary(speakers.map { ($0.label, $0) }, uniquingKeysWith: { first, _ in first })
        return Transcript(lines: lines.map { line in
            let speaker = byLabel[line.speaker]
            return TranscriptLine(
                speaker: Speaker(name: speaker?.name ?? line.speaker, isMe: speaker?.isMe ?? false),
                start: .seconds(line.start),
                end: .seconds(line.end),
                text: line.text,
                words: line.words.map { TranscriptWord(text: $0.text, start: .seconds($0.start), end: .seconds($0.end)) }
            )
        }, incomplete: incompleteRanges)
    }

    private var incompleteRanges: [Range<Duration>] {
        var merged: [(start: Double, end: Double)] = []
        for piece in (incompletePieces ?? []).sorted(by: { $0.start < $1.start }) {
            if let last = merged.last, piece.start <= last.end {
                merged[merged.count - 1].end = max(last.end, piece.end)
            } else {
                merged.append((piece.start, max(piece.start, piece.end)))
            }
        }
        return merged.map { Duration.seconds($0.start)..<Duration.seconds($0.end) }
    }
}
