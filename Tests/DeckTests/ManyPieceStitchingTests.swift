@testable import DeckMeetings
import Foundation
import Testing

struct ManyPieceStitchingTests {
    @Test func sevenPiecesKeepEveryWordOnceAndSpeakersStable() {
        let duration = 1_929.0
        let ranges = PiecePlanner(limits: FakeTranscriber().limits).ranges(for: duration)
        let pieces = ranges.enumerated().map { index, range in
            StitchedPiece(start: range.start, end: range.end, turns: turns(from: range.start, to: range.end, swapped: index % 2 == 1))
        }
        let stitched = TranscriptStitcher().stitch(pieces)
        let words = stitched.turns.flatMap(\.words)
        let seconds = words.map { Int($0.start.rounded()) }
        #expect(seconds == Array(0..<Int(duration)))
        #expect(stitched.speakers.count == 2)
        for turn in stitched.turns {
            for word in turn.words {
                let expected = speaker(at: Int(word.start.rounded())) == "a" ? "speaker-1" : "speaker-2"
                #expect(turn.speaker == expected)
            }
        }
    }

    @Test func quietSpeakerAcrossABoundaryIsCarriedOver() {
        let first = StitchedPiece(start: 0, end: 300, turns: [turn("spk_1", from: 0, to: 140), turn("spk_2", from: 150, to: 300)])
        let second = StitchedPiece(start: 285, end: 585, turns: [turn("spk_2", from: 0, to: 15), turn("spk_1", from: 40, to: 200)])
        let stitched = TranscriptStitcher().stitch([first, second])
        #expect(stitched.speakers == ["speaker-1", "speaker-2"])
        #expect(stitched.turns.map(\.speaker) == ["speaker-1", "speaker-2", "speaker-1"])
    }

    @Test func levelsKeepTheMicrophoneAndTheCallApart() {
        let first = StitchedPiece(start: 0, end: 300, turns: [turn("spk_1", from: 0, to: 290)])
        let second = StitchedPiece(start: 285, end: 585, turns: [turn("spk_1", from: 30, to: 290)])
        var mic = [Float](repeating: 0, count: 1_200)
        var system = [Float](repeating: 0, count: 1_200)
        for index in 0..<600 { mic[index] = 0.1 }
        for index in 600..<1_200 { system[index] = 0.1 }
        let envelope = LevelEnvelope(mic: mic, system: system)
        #expect(TranscriptStitcher().stitch([first, second], envelope: envelope).speakers.count == 2)
        #expect(TranscriptStitcher().stitch([first, second]).speakers.count == 1)
    }

    @Test func speakerWhoLeftEarlierDoesNotBlockCarryingOver() {
        let first = StitchedPiece(start: 0, end: 300, turns: [turn("spk_3", from: 0, to: 150), turn("spk_1", from: 150, to: 300)])
        let second = StitchedPiece(start: 285, end: 585, turns: [
            turn("spk_1", from: 0, to: 15), turn("spk_2", from: 20, to: 200), turn("spk_1", from: 210, to: 300)
        ])
        let third = StitchedPiece(start: 570, end: 870, turns: [turn("spk_1", from: 0, to: 15), turn("spk_2", from: 30, to: 200)])
        let stitched = TranscriptStitcher().stitch([first, second, third])
        #expect(stitched.speakers.count == 3)
        #expect(stitched.turns.last?.speaker == "speaker-3")
    }

    @Test func aFewWordsUnderAnotherLabelDoNotBlockCarryingOver() {
        let first = StitchedPiece(start: 0, end: 300, turns: [
            turn("spk_1", from: 0, to: 140), turn("spk_3", from: 140, to: 142), turn("spk_2", from: 150, to: 300)
        ])
        let second = StitchedPiece(start: 285, end: 585, turns: [turn("spk_2", from: 0, to: 15), turn("spk_1", from: 40, to: 200)])
        let stitched = TranscriptStitcher().stitch([first, second])
        #expect(stitched.speakers.count == 3)
        #expect(stitched.turns.last?.speaker == "speaker-1")
    }

    @Test func levelsPairTwoQuietSpeakersAcrossABoundary() {
        let first = StitchedPiece(start: 0, end: 300, turns: [
            turn("spk_1", from: 0, to: 100), turn("spk_2", from: 100, to: 200), turn("spk_3", from: 200, to: 300)
        ])
        let second = StitchedPiece(start: 285, end: 585, turns: [
            turn("spk_3", from: 0, to: 15), turn("spk_b", from: 30, to: 100), turn("spk_a", from: 110, to: 200)
        ])
        var mic = [Float](repeating: 0, count: 1_200)
        var system = [Float](repeating: 0.1, count: 1_200)
        for index in Array(0..<200) + Array(790..<970) {
            mic[index] = 0.1
            system[index] = 0
        }
        let stitched = TranscriptStitcher().stitch([first, second], envelope: LevelEnvelope(mic: mic, system: system))
        #expect(stitched.speakers.count == 3)
        let late = stitched.turns.filter { $0.start > 300 }.map(\.speaker)
        #expect(late == ["speaker-2", "speaker-1"])
    }

    private func turn(_ label: String, from start: Int, to end: Int) -> PieceTurn {
        let words = (start..<end).map { PieceWord(text: "\(label)w\($0)", start: Double($0), end: Double($0) + 0.4) }
        return PieceTurn(speaker: label, start: Double(start), end: Double(end), text: "", language: "sk", words: words)
    }

    private func speaker(at second: Int) -> String {
        (second / 20) % 2 == 0 ? "a" : "b"
    }

    private func turns(from start: Double, to end: Double, swapped: Bool) -> [PieceTurn] {
        var turns: [PieceTurn] = []
        for second in Int(start.rounded(.up))..<Int(end.rounded(.up)) {
            let real = speaker(at: second)
            let label = (real == "a") != swapped ? "spk_1" : "spk_2"
            let offset = Double(second) - start
            let word = PieceWord(text: "word\(second)", start: offset, end: offset + 0.4)
            if var last = turns.last, last.speaker == label {
                last.words.append(word)
                last.end = word.end
                turns[turns.count - 1] = last
            } else {
                turns.append(PieceTurn(speaker: label, start: word.start, end: word.end, text: "", language: "sk", words: [word]))
            }
        }
        return turns
    }
}
