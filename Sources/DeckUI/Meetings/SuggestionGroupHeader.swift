import DeckState
import SwiftUI

struct SuggestionGroupHeader: View {
    @Environment(\.colorScheme) private var scheme
    var group: SuggestionGroup
    var now: Date
    var isSelected: Bool
    var onToggle: () -> Void
    var onAddAll: () -> Void

    var body: some View {
        let palette = Palette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
        HStack(spacing: Spacing.m) {
            Button(action: onToggle) {
                HStack(alignment: .top, spacing: Spacing.s) {
                    Image(systemName: group.isExpanded ? "chevron.down" : "chevron.right")
                        .font(TypeScale.chevron)
                        .padding(.top, Spacing.xxs)
                        .foregroundStyle(palette.text3)
                        .frame(width: Metrics.chevron, alignment: .leading)
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text(group.meeting.title).font(TypeScale.groupTitle).lineLimit(1)
                        Text(subtitle).font(TypeScale.meta).foregroundStyle(palette.text2).lineLimit(1)
                    }
                    Spacer(minLength: .zero)
                }
                .padding(.vertical, Spacing.xs)
                .padding(.horizontal, Spacing.xxs)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if group.isExpanded && group.pending > 1 {
                MeetingButton(title: "Add all", key: "⇧A", height: Metrics.compactButton, font: TypeScale.compactButton, action: onAddAll)
            } else {
                Text(group.pending == 1 ? "1 to-do" : "\(group.pending) to-dos")
                    .font(TypeScale.caption)
                    .foregroundStyle(palette.text3)
                    .fixedSize()
            }
        }
        .foregroundStyle(isSelected ? palette.selectionText : palette.text)
        .padding(.vertical, Spacing.xs)
        .padding(.leading, Spacing.groupLeading)
        .padding(.trailing, Spacing.groupTrailing)
        .background(isSelected ? palette.selectionBackground : .clear, in: shape)
        .overlay { shape.strokeBorder(isSelected ? palette.selectionBorder : .clear, lineWidth: Spacing.hairline) }
        .animation(.easeOut(duration: Motion.selection), value: isSelected)
    }

    private var subtitle: String {
        let day = MeetingFormat.day(group.meeting.start, now: now)
        guard !group.isExpanded, let first = group.suggestions.first else { return day }
        return "\(day) · \(first.title)"
    }
}
