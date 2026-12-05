import DeckCore
import SwiftUI

enum SpeakerTint {
    static func color(for speaker: Speaker, in transcript: Transcript, palette: Palette) -> Color {
        if speaker.isMe { return palette.accent }
        let others = transcript.lines.map(\.speaker).filter { !$0.isMe }.map(\.name)
        let order = others.reduce(into: [String]()) { names, name in
            if !names.contains(name) { names.append(name) }
        }
        let tints = [palette.hot, palette.ok, palette.text2]
        let index = order.firstIndex(of: speaker.name) ?? tints.count - 1
        return tints[min(index, tints.count - 1)]
    }
}
