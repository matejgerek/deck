import DeckCore
import SwiftUI

struct SummaryList: View {
    @Environment(\.colorScheme) private var scheme
    var summary: MeetingSummary

    var body: some View {
        let palette = Palette.current(scheme)
        VStack(alignment: .leading, spacing: Spacing.xl) {
            ForEach(Array(summary.points.enumerated()), id: \.offset) { _, point in
                HStack(alignment: .firstTextBaseline, spacing: .zero) {
                    Text("•").frame(width: Spacing.summaryIndent, alignment: .leading)
                    Text(point)
                        .lineSpacing(Spacing.summaryLine)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(TypeScale.summary)
                .foregroundStyle(palette.text)
            }
        }
    }
}
