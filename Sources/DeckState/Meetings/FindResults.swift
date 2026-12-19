import DeckCore

struct FindResults {
    let needle: String
    let speaker: String?
    let lines: [TranscriptLine]
    let matches: [Int]

    func answers(needle: String, speaker: String?, lines: [TranscriptLine]) -> Bool {
        self.needle == needle && self.speaker == speaker && self.lines == lines
    }
}
