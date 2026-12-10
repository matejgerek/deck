import DeckCore
import SwiftUI

struct TranscriptList: View {
    @Environment(\.colorScheme) private var scheme
    var transcript: Transcript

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
                            .foregroundStyle(tint.color(for: line.speaker))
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

    private var incompleteNote: String {
        let ranges = transcript.incomplete.map { "\(MeetingFormat.clock($0.lowerBound))–\(MeetingFormat.clock($0.upperBound))" }
        return "Some speech may be missing around \(ranges.joined(separator: ", "))."
    }
}
