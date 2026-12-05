import DeckCore
import SwiftUI

struct TranscriptList: View {
    @Environment(\.colorScheme) private var scheme
    var transcript: Transcript

    var body: some View {
        let palette = Palette.current(scheme)
        VStack(alignment: .leading, spacing: Spacing.xl) {
            ForEach(Array(transcript.lines.enumerated()), id: \.offset) { _, line in
                HStack(alignment: .top, spacing: Spacing.l) {
                    Text(MeetingFormat.clock(line.start))
                        .font(TypeScale.stamp)
                        .foregroundStyle(palette.text3)
                        .frame(width: Metrics.timeColumn, alignment: .leading)
                        .padding(.top, Spacing.xxs)
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text(line.speaker.name)
                            .font(TypeScale.speaker)
                            .foregroundStyle(SpeakerTint.color(for: line.speaker, in: transcript, palette: palette))
                        Text(line.text)
                            .font(TypeScale.transcript)
                            .lineSpacing(Spacing.transcriptLine)
                            .foregroundStyle(palette.text)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}
