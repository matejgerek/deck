import DeckCore
import SwiftUI

struct SpeakerTint {
    private let palette: Palette
    private let order: [String: Int]

    init(transcript: Transcript, palette: Palette) {
        self.palette = palette
        var order: [String: Int] = [:]
        for line in transcript.lines where !line.speaker.isMe && order[line.speaker.name] == nil {
            order[line.speaker.name] = order.count
        }
        self.order = order
    }

    func color(for speaker: Speaker) -> Color {
        if speaker.isMe { return palette.accent }
        let tints = [palette.hot, palette.ok, palette.text2]
        let index = order[speaker.name] ?? tints.count - 1
        return tints[min(index, tints.count - 1)]
    }
}
