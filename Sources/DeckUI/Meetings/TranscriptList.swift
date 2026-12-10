import DeckCore
import SwiftUI

struct TranscriptList: View {
    @Environment(\.colorScheme) private var scheme
    var transcript: Transcript
    var highlighted: Int?

    var body: some View {
        let palette = Palette.current(scheme)
        let tint = SpeakerTint(transcript: transcript, palette: palette)
        LazyVStack(alignment: .leading, spacing: Spacing.xl) {
            if !transcript.incomplete.isEmpty {
                Text(incompleteNote)
                    .font(TypeScale.note)
                    .foregroundStyle(palette.warn)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(Array(transcript.lines.enumerated()), id: \.offset) { index, line in
                HStack(alignment: .top, spacing: Spacing.l) {
                    Text(MeetingFormat.clock(line.start))
                        .font(TypeScale.stamp)
                        .foregroundStyle(palette.text3)
                        .frame(width: Metrics.timeColumn, alignment: .leading)
                        .padding(.top, Spacing.xxs)
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text(line.speaker.name)
                            .font(TypeScale.speaker)
                            .foregroundStyle(tint.color(for: line.speaker))
                        Text(line.text)
                            .font(TypeScale.transcript)
                            .lineSpacing(Spacing.transcriptLine)
                            .foregroundStyle(palette.text)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(Spacing.highlightInset)
                .background(
                    index == highlighted ? palette.selectionBackground : .clear,
                    in: RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                )
                .padding(-Spacing.highlightInset)
                .animation(.easeOut(duration: Motion.lineHighlight), value: highlighted)
                .id(index)
            }
        }
    }

    private var incompleteNote: String {
        let ranges = transcript.incomplete.map { "\(MeetingFormat.clock($0.lowerBound))–\(MeetingFormat.clock($0.upperBound))" }
        return "Some speech may be missing around \(ranges.joined(separator: ", "))."
    }
}
