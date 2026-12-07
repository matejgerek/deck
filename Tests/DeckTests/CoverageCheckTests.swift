@testable import DeckMeetings
import Foundation
import Testing

struct CoverageCheckTests {
    private let check = CoverageCheck()

    @Test func countsWindowsWhereEitherChannelCarriesSpeech() {
        let mic: [Float] = [0.05, 0.05, 0, 0, 0.0001, 0, 0, 0, 0, 0]
        let system: [Float] = [0, 0, 0.08, 0.08, 0, 0.0002, 0, 0, 0.08, 0]
        let envelope = LevelEnvelope(mic: mic, system: system)
        #expect(check.speechSeconds(in: envelope, from: 0, to: 5) == 2.5)
        #expect(check.speechSeconds(in: envelope, from: 1, to: 2) == 1)
        #expect(check.speechSeconds(in: envelope, from: 4.5, to: 100) == 0)
    }

    @Test func noiseOnASilentChannelDoesNotCountAsSpeech() {
        let hiss = [Float](repeating: 0.000_5, count: 600)
        var system = [Float](repeating: 0, count: 600)
        for index in 0..<40 { system[index] = 0.1 }
        let envelope = LevelEnvelope(mic: hiss, system: system)
        #expect(check.speechSeconds(in: envelope, from: 0, to: 300) == 20)
    }

    @Test func quietPiecesAreNeverThin() {
        let empty = FakeTranscriber.transcript(words: 0)
        #expect(!check.evaluate(empty, speechSeconds: 30).isThin)
        #expect(!check.evaluate(empty, speechSeconds: nil).isThin)
    }

    @Test func flagsPiecesFarBelowConversationalPace() {
        #expect(check.evaluate(FakeTranscriber.transcript(words: 29), speechSeconds: 858).isThin)
        #expect(check.evaluate(FakeTranscriber.transcript(words: 369), speechSeconds: 864).isThin)
        #expect(check.evaluate(FakeTranscriber.transcript(words: 0), speechSeconds: 60).isThin)
    }

    @Test func acceptsSlowButNormalSpeech() {
        #expect(!check.evaluate(FakeTranscriber.transcript(words: 160), speechSeconds: 240).isThin)
        #expect(!check.evaluate(FakeTranscriber.transcript(words: 30), speechSeconds: 50).isThin)
        #expect(check.evaluate(FakeTranscriber.transcript(words: 160), speechSeconds: 240).wordsPerSpeechMinute == 40)
    }

    @Test func countsWordsInTurnsWithoutTimings() {
        let turn = PieceTurn(speaker: "spk_1", start: 0, end: 10, text: "dobre  rano vsetci\nako sa mate", language: "sk", words: [])
        #expect(PieceTranscript(turns: [turn], usage: .zero).wordCount == 6)
    }
}
