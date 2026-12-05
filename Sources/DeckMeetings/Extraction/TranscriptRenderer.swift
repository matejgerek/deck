import Foundation

enum TranscriptRenderer {
    static func render(_ transcript: TranscriptFile) -> String {
        let speakers = Dictionary(transcript.speakers.map { ($0.label, $0) }, uniquingKeysWith: { first, _ in first })
        return transcript.lines.map { line in
            let speaker = speakers[line.speaker]
            let name = speaker.map { $0.isMe ? "\($0.label) (me)" : $0.label } ?? line.speaker
            return "[\(timestamp(line.start))] \(name): \(line.text)"
        }.joined(separator: "\n")
    }

    static func timestamp(_ seconds: Double) -> String {
        let total = Int(seconds)
        return String(format: "%02d:%02d:%02d", total / 3600, total / 60 % 60, total % 60)
    }
}
