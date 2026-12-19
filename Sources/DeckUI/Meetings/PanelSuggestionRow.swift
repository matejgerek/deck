import DeckCore
import DeckState
import SwiftUI

struct PanelSuggestionRow: View {
    @Environment(\.colorScheme) private var scheme
    var suggestion: SuggestedTodo
    var display: SuggestionDisplay
    var now: Date
    var isSelected: Bool
    var place: PlaceChoice?
    var onAdd: () -> Void
    var onSkip: () -> Void

    var body: some View {
        let palette = Palette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
        HStack(alignment: .top, spacing: Spacing.l) {
            VStack(alignment: .leading, spacing: Spacing.suggestionMetaTop) {
                Text(suggestion.title)
                    .font(TypeScale.panelSuggestion)
                    .fixedSize(horizontal: false, vertical: true)
                Text(MeetingFormat.suggestionMeta(suggestion, now: now))
                    .font(TypeScale.note)
                    .opacity(Metrics.suggestionMetaOpacity)
                if let place {
                    PlaceChip(place)
                }
            }
            Spacer(minLength: .zero)
            switch display {
            case .pending:
                HStack(spacing: Spacing.s) {
                    MeetingButton(title: "A", height: Metrics.panelButton, action: onAdd)
                        .accessibilityLabel("Add suggested to-do")
                        .help("Add suggested to-do")
                    MeetingButton(title: "X", height: Metrics.panelButton, action: onSkip)
                        .accessibilityLabel("Skip suggested to-do")
                        .help("Skip suggested to-do")
                }
            case .added:
                Text("Added").font(TypeScale.note).foregroundStyle(palette.ok).fixedSize()
            case .skipped:
                Text("Skipped").font(TypeScale.note).foregroundStyle(palette.text3).fixedSize()
            }
        }
        .foregroundStyle(isSelected ? palette.selectionText : palette.text)
        .padding(.vertical, Spacing.suggestionVertical)
        .padding(.horizontal, Spacing.xl)
        .background(isSelected ? palette.selectionBackground : .clear, in: shape)
        .overlay { shape.strokeBorder(isSelected ? palette.selectionBorder : palette.divider, lineWidth: Spacing.hairline) }
        .opacity(display == .skipped ? Metrics.skippedOpacity : 1)
    }
}
