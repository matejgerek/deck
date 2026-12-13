import DeckCore
import DeckState
import SwiftUI

struct SpeakerChips: View {
    @Environment(\.click) private var click
    @Environment(\.colorScheme) private var scheme
    let store: MeetingPanelStore
    let tint: SpeakerTint

    var body: some View {
        let palette = Palette.current(scheme)
        let shares = store.speakerShares
        HStack(spacing: Spacing.m) {
            ForEach(Array(shares.enumerated()), id: \.element.id) { position, share in
                chip(share, number: position + 1, palette: palette)
            }
            Spacer(minLength: .zero)
            Button { click("panel.renameSpeaker") { store.startRenameFocused() } } label: {
                HStack(spacing: Spacing.xs) {
                    Text("Rename")
                    Keycap("N")
                }
                .font(TypeScale.compactButton)
                .foregroundStyle(palette.text2)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func chip(_ share: SpeakerShare, number: Int, palette: Palette) -> some View {
        let isOn = store.speakerFilter == share.speaker.name
        let shape = Capsule(style: .continuous)
        return Button { click("panel.speaker") { store.toggleSpeaker(share.speaker.name) } } label: {
            HStack(spacing: Spacing.s) {
                Circle().fill(tint.color(for: share.speaker)).frame(width: Metrics.speakerDot, height: Metrics.speakerDot)
                Text(share.speaker.name).foregroundStyle(isOn ? palette.selectionText : palette.text)
                Text(share.share.formatted(.percent.precision(.fractionLength(0)))).foregroundStyle(palette.text3)
                if number < 10 {
                    Keycap("\(number)")
                }
            }
            .font(TypeScale.compactButton)
            .padding(.horizontal, Spacing.chipHorizontal)
            .padding(.vertical, Spacing.chipVertical)
            .background(isOn ? palette.selectionBackground : palette.buttonBackground, in: shape)
            .overlay { shape.strokeBorder(isOn ? palette.selectionBorder : palette.buttonBorder, lineWidth: Spacing.hairline) }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .help(isOn ? "Show everyone" : "Show only \(share.speaker.name)")
    }
}
