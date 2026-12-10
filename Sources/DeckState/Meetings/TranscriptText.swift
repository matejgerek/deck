import DeckCore
import Foundation

public enum TranscriptText {
    public static func plain(_ transcript: Transcript) -> String {
        transcript.lines
            .map { "[\(clock($0.start))] \($0.speaker.name): \($0.text)" }
            .joined(separator: "\n")
    }

    public static func line(matching sentence: String, in transcript: Transcript) -> Int? {
        let needle = normalized(sentence)
        guard !needle.isEmpty else { return nil }
        return transcript.lines.firstIndex { normalized($0.text).contains(needle) }
    }

    private static func normalized(_ text: String) -> String {
        text.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    static func clock(_ offset: Duration) -> String {
        let seconds = max(0, Int(offset.components.seconds))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}
