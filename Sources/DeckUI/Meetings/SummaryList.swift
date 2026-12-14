import DeckCore
import DeckState
import SwiftUI

struct SummaryList: View {
    @Environment(\.colorScheme) private var scheme
    var summary: MeetingSummary
    var store: MeetingPanelStore

    var body: some View {
        let palette = Palette.current(scheme)
        let matches = Set(store.findMatches)
        let current = store.currentMatch
        let needle = store.findNeedle
        VStack(alignment: .leading, spacing: Spacing.xl) {
            ForEach(Array(summary.points.enumerated()), id: \.offset) { index, point in
                let isLit = index == current
                HStack(alignment: .firstTextBaseline, spacing: .zero) {
                    Text("•").frame(width: Spacing.summaryIndent, alignment: .leading)
                    Text(FindHighlight.text(point, needle: matches.contains(index) ? needle : "", palette: palette))
                        .lineSpacing(Spacing.summaryLine)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(TypeScale.summary)
                .foregroundStyle(palette.text)
                .frame(maxWidth: .infinity, alignment: .leading)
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
}
