import DeckState
import SwiftUI

struct GapRow: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.columnFocus) private var columnFocus
    let gap: FreeGap
    let isSelected: Bool
    let showsAction: Bool

    var body: some View {
        let palette = Palette.current(scheme)
        let style = SelectionStyle(palette: palette, focus: columnFocus)
        let shape = RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
        HStack(spacing: Spacing.l) {
            Rectangle()
                .fill(.clear)
                .frame(width: Metrics.calendarBar, height: Metrics.gapBarHeight)
                .overlay(alignment: .leading) {
                    Line()
                        .stroke(
                            palette.text.opacity(Metrics.gapBarOpacity),
                            style: StrokeStyle(lineWidth: Metrics.gapBar, dash: Metrics.gapDot)
                        )
                        .frame(width: Metrics.gapBar)
                }
            Text(DeckFormat.time(gap.start))
                .font(TypeScale.time)
                .foregroundStyle(palette.text3)
                .frame(width: Metrics.timeColumn, alignment: .leading)
            let free = Text("\(DeckFormat.length(minutes: gap.minutes)) free").foregroundStyle(palette.ok)
            let until = Text("until \(DeckFormat.time(gap.end))").foregroundStyle(palette.text3)
            Text("\(free) \(until)")
                .font(TypeScale.gap)
                .lineLimit(1)
                .layoutPriority(1)
            Spacer(minLength: .zero)
            if showsAction {
                HStack(spacing: Spacing.s) {
                    Text("Block")
                    Keycap("B")
                }
                .font(TypeScale.caption)
                .foregroundStyle(palette.text3)
                .fixedSize()
            }
        }
        .padding(.vertical, Spacing.xs)
        .padding(.horizontal, Spacing.rowHorizontal)
        .background(isSelected ? style.background : .clear, in: shape)
        .overlay { shape.strokeBorder(isSelected ? style.border : .clear, lineWidth: Spacing.hairline) }
        .contentShape(shape)
        .accessibilityElement(children: .combine)
    }
}
