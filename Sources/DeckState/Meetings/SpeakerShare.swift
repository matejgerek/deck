import DeckCore
import Foundation

public struct SpeakerShare: Hashable, Sendable, Identifiable {
    public var speaker: Speaker
    public var share: Double

    public var id: String { speaker.name }

    static func shares(in transcript: Transcript) -> [SpeakerShare] {
        var order: [String] = []
        var speakers: [String: Speaker] = [:]
        var seconds: [String: Double] = [:]
        for line in transcript.lines {
            let name = line.speaker.name
            if speakers[name] == nil {
                order.append(name)
                speakers[name] = line.speaker
            }
            let length = line.end - line.start
            seconds[name, default: 0] += max(0, Double(length.components.seconds) + Double(length.components.attoseconds) / 1e18)
        }
        let total = seconds.values.reduce(0, +)
        return order.compactMap { name in
            speakers[name].map { SpeakerShare(speaker: $0, share: total > 0 ? (seconds[name] ?? 0) / total : 0) }
        }
    }
}
