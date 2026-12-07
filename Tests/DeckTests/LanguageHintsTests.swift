import DeckCore
@testable import DeckMeetings
import Foundation
import Testing

struct LanguageHintsTests {
    @Test func retryPrefersLanguagesHeardInThisMeeting() {
        let hints = LanguageHints(meeting: ["sk"], recent: ["en"])
        #expect(hints.forRetry(detected: ["cs", "en"]) == ["cs", "en"])
        #expect(hints.forRetry(detected: []) == ["sk"])
        #expect(LanguageHints(recent: ["en"]).forRetry(detected: []) == ["en"])
        #expect(LanguageHints().forRetry(detected: []).isEmpty)
    }

    @Test func recentLanguagesComeFromFrequentMeetingsOnly() {
        let base = Date(timeIntervalSince1970: 1_800_000_000)
        func meeting(_ id: String, _ languages: [String], daysAgo: Double) -> Meeting {
            Meeting(
                id: MeetingID(rawValue: id), title: id, start: base.addingTimeInterval(-daysAgo * 86_400),
                languages: languages, audioFolder: URL(fileURLWithPath: "/tmp")
            )
        }
        let meetings = [
            meeting("now", ["de"], daysAgo: 0),
            meeting("a", ["sk", "en"], daysAgo: 1),
            meeting("b", ["sk"], daysAgo: 2),
            meeting("c", ["sk", "en"], daysAgo: 3),
            meeting("d", ["fr"], daysAgo: 4),
            meeting("e", [], daysAgo: 5),
        ]
        #expect(LanguageHints.recent(from: meetings, excluding: MeetingID(rawValue: "now")) == ["sk", "en"])
        #expect(LanguageHints.recent(from: [], excluding: MeetingID(rawValue: "now")).isEmpty)
    }

    @Test func detectsLanguagesFromPieceTurns() {
        let turns = [
            FakeTranscriber.transcript(words: 90, language: "sk-SK").turns,
            FakeTranscriber.transcript(words: 30, language: "en").turns,
            FakeTranscriber.transcript(words: 2, language: "de").turns,
        ].flatMap { $0 }
        #expect(TranscriptBuilder.languages(turns) == ["sk", "en"])
    }

    @Test func hintedKeysDifferOnlyWhenThereIsAHint() {
        #expect(PieceKey.hinted("abc", languages: []) == "abc")
        #expect(PieceKey.hinted("abc", languages: ["sk"]) != "abc")
        #expect(PieceKey.hinted("abc", languages: ["sk"]) != PieceKey.hinted("abc", languages: ["sk", "en"]))
    }
}
