import DeckCore
import DeckState
import SwiftUI

struct TranscriptList: View {
    @Environment(\.click) private var click
    @Environment(\.colorScheme) private var scheme
    var transcript: Transcript
    var store: MeetingPanelStore

    var body: some View {
        let palette = Palette.current(scheme)
        let tint = SpeakerTint(transcript: transcript, palette: palette)
        let matches = Set(store.findMatches)
        let current = store.currentMatch
        let needle = store.findNeedle
        LazyVStack(alignment: .leading, spacing: Spacing.xl) {
            if store.speakerShares.count > 1 {
                SpeakerChips(store: store, tint: tint)
            }
            if !transcript.incomplete.isEmpty {
                Text(incompleteNote)
                    .font(TypeScale.note)
                    .foregroundStyle(palette.warn)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(store.visibleLines, id: \.self) { index in
                let line = transcript.lines[index]
                let isLit = index == current || index == store.highlightedLine
                HStack(alignment: .top, spacing: Spacing.l) {
                    Text(MeetingFormat.clock(line.start))
                        .font(TypeScale.stamp)
                        .foregroundStyle(palette.text3)
                        .frame(width: Metrics.timeColumn, alignment: .leading)
                        .padding(.top, Spacing.xxs)
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Button { click("panel.renameSpeaker") { store.startRename(line.speaker.name) } } label: {
                            Text(line.speaker.name)
                                .font(TypeScale.speaker)
                                .foregroundStyle(tint.color(for: line.speaker))
                        }
                        .buttonStyle(.plain)
                        .help("Rename \(line.speaker.name)")
                        Text(FindHighlight.text(line.text, needle: matches.contains(index) ? needle : "", palette: palette))
                            .font(TypeScale.transcript)
                            .lineSpacing(Spacing.transcriptLine)
                            .foregroundStyle(palette.text)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(Spacing.highlightInset)
                .background(
                    isLit ? palette.selectionBackground : .clear,
                    in: RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                )
                .padding(-Spacing.highlightInset)
                .animation(.easeOut(duration: Motion.lineHighlight), value: isLit)
                .id(index)
            }
        }
    }

    private var incompleteNote: String {
        let ranges = transcript.incomplete.map { "\(MeetingFormat.clock($0.lowerBound))–\(MeetingFormat.clock($0.upperBound))" }
        return "Some speech may be missing around \(ranges.joined(separator: ", "))."
    }
}
