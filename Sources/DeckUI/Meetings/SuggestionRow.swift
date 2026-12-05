import DeckCore
import DeckState
import SwiftUI

struct SuggestionRow: View {
    @Environment(\.colorScheme) private var scheme
    var suggestion: SuggestedTodo
    var display: SuggestionDisplay
    var now: Date
    var isSelected: Bool
    var onAdd: () -> Void
    var onSkip: () -> Void

    var body: some View {
        let palette = Palette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
        HStack(alignment: .top, spacing: Spacing.l) {
            VStack(alignment: .leading, spacing: Spacing.suggestionMetaTop) {
                Text(suggestion.title).font(TypeScale.suggestionTitle)
                Text(MeetingFormat.suggestionMeta(suggestion, now: now))
                    .font(TypeScale.meta)
                    .foregroundStyle(palette.text2)
            }
            Spacer(minLength: .zero)
            switch display {
            case .pending:
                MeetingButton(title: "✓", height: Metrics.itemButton, action: onAdd)
                MeetingButton(title: "✕", height: Metrics.itemButton, action: onSkip)
            case .added:
                Text("✓ Added to Things").font(TypeScale.note).foregroundStyle(palette.ok).fixedSize()
            case .skipped:
                Text("Skipped").font(TypeScale.note).foregroundStyle(palette.text3).fixedSize()
            }
        }
        .foregroundStyle(isSelected ? palette.selectionText : palette.text)
        .padding(.vertical, Spacing.suggestionVertical)
        .padding(.horizontal, Spacing.xl)
        .background(background(palette), in: shape)
        .overlay { shape.strokeBorder(isSelected ? palette.selectionBorder : palette.divider, lineWidth: Spacing.hairline) }
        .opacity(display == .pending ? 1 : Metrics.suggestionMetaOpacity)
        .animation(.easeOut(duration: Motion.selection), value: isSelected)
    }

    private func background(_ palette: Palette) -> Color {
        if isSelected { return palette.selectionBackground }
        return display == .added ? palette.nowBackground : .clear
    }
}
