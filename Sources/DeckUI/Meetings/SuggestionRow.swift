import DeckCore
import DeckState
import SwiftUI

struct SuggestionRow: View {
    @Environment(\.palette) private var palette
    @Environment(\.columnFocus) private var columnFocus
    var suggestion: SuggestedTodo
    var display: SuggestionDisplay
    var now: Date
    var isSelected: Bool
    var place: PlaceChoice?
    var inPanel = false
    var onAdd: () -> Void
    var onSkip: () -> Void

    var body: some View {
        let style = SelectionStyle(palette: palette, focus: columnFocus)
        let shape = RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
        HStack(alignment: .top, spacing: Spacing.l) {
            VStack(alignment: .leading, spacing: Spacing.suggestionMetaTop) {
                Text(suggestion.title)
                    .font(inPanel ? TypeScale.panelSuggestion : TypeScale.suggestionTitle)
                    .fixedSize(horizontal: false, vertical: inPanel)
                Text(MeetingFormat.suggestionMeta(suggestion, now: now))
                    .font(inPanel ? TypeScale.note : TypeScale.meta)
                    .foregroundStyle(inPanel ? AnyShapeStyle(.primary) : AnyShapeStyle(palette.text2))
                    .opacity(inPanel ? Metrics.suggestionMetaOpacity : 1)
                if let place { PlaceChip(place) }
            }
            Spacer(minLength: .zero)
            trailing(palette)
        }
        .foregroundStyle(isSelected ? (inPanel ? palette.selectionText : style.text) : palette.text)
        .padding(.vertical, Spacing.suggestionVertical)
        .padding(.horizontal, Spacing.xl)
        .background(background(palette, style), in: shape)
        .overlay {
            shape.strokeBorder(
                isSelected ? (inPanel ? palette.selectionBorder : style.border) : palette.divider,
                lineWidth: Spacing.hairline
            )
        }
        .opacity(rowOpacity)
    }

    @ViewBuilder
    private func trailing(_ palette: Palette) -> some View {
        switch display {
        case .pending:
            HStack(spacing: Spacing.s) {
                MeetingButton(title: inPanel ? "A" : "✓", height: inPanel ? Metrics.panelButton : Metrics.itemButton, action: onAdd)
                MeetingButton(title: inPanel ? "X" : "✕", height: inPanel ? Metrics.panelButton : Metrics.itemButton, action: onSkip)
            }
        case .added:
            Text(inPanel ? "Added" : "✓ Added").font(TypeScale.note).foregroundStyle(palette.ok).fixedSize()
        case .skipped:
            Text("Skipped").font(TypeScale.note).foregroundStyle(palette.text3).fixedSize()
        }
    }

    private var rowOpacity: Double {
        if inPanel { return display == .skipped ? Metrics.skippedOpacity : 1 }
        return display == .pending ? 1 : Metrics.suggestionMetaOpacity
    }

    private func background(_ palette: Palette, _ style: SelectionStyle) -> Color {
        if isSelected { return inPanel ? palette.selectionBackground : style.background }
        return !inPanel && display == .added ? palette.nowBackground : .clear
    }
}
