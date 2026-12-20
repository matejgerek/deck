import DeckCore
import DeckState
import SwiftUI

struct SuggestionRow: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.columnFocus) private var columnFocus
    var suggestion: SuggestedTodo
    var display: SuggestionDisplay
    var now: Date
    var isSelected: Bool
    var place: PlaceChoice?
    var onAdd: () -> Void
    var onSkip: () -> Void

    var body: some View {
        let palette = Palette.current(scheme)
        let style = SelectionStyle(palette: palette, focus: columnFocus)
        let shape = RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
        HStack(alignment: .top, spacing: Spacing.l) {
            VStack(alignment: .leading, spacing: Spacing.suggestionMetaTop) {
                Text(suggestion.title).font(TypeScale.suggestionTitle)
                Text(MeetingFormat.suggestionMeta(suggestion, now: now))
                    .font(TypeScale.meta)
                    .foregroundStyle(palette.text2)
                if let place {
                    PlaceChip(place)
                }
            }
            Spacer(minLength: .zero)
            switch display {
            case .pending:
                MeetingButton(title: "✓", height: Metrics.itemButton, action: onAdd)
                    .accessibilityLabel("Add suggested to-do")
                    .help("Add suggested to-do")
                MeetingButton(title: "✕", height: Metrics.itemButton, action: onSkip)
                    .accessibilityLabel("Skip suggested to-do")
                    .help("Skip suggested to-do")
            case .added:
                Text("✓ Added").font(TypeScale.note).foregroundStyle(palette.ok).fixedSize()
            case .skipped:
                Text("Skipped").font(TypeScale.note).foregroundStyle(palette.text3).fixedSize()
            }
        }
        .foregroundStyle(isSelected ? style.text : palette.text)
        .padding(.vertical, Spacing.suggestionVertical)
        .padding(.horizontal, Spacing.xl)
        .background(background(palette, style), in: shape)
        .overlay { shape.strokeBorder(isSelected ? style.border : palette.divider, lineWidth: Spacing.hairline) }
        .opacity(display == .pending ? 1 : Metrics.suggestionMetaOpacity)
    }

    private func background(_ palette: Palette, _ style: SelectionStyle) -> Color {
        if isSelected { return style.background }
        return display == .added ? palette.nowBackground : .clear
    }
}
