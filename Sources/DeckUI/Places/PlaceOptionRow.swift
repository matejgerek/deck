import DeckState
import SwiftUI

struct PlaceOptionRow: View {
    @Environment(\.colorScheme) private var scheme
    var option: PlaceOption
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        let palette = Palette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
        Button(action: action) {
            HStack(spacing: Spacing.l) {
                PlaceIcon(option.choice.kind)
                Text(option.choice.title).font(TypeScale.placeOption).lineLimit(1)
                if let note = option.note {
                    Text(note).font(TypeScale.placeNote).foregroundStyle(palette.text3).lineLimit(1)
                }
                Spacer(minLength: .zero)
                if option.isCurrent {
                    Text("Current").font(TypeScale.placeCurrent).foregroundStyle(palette.ok)
                }
            }
            .foregroundStyle(isSelected ? palette.selectionText : palette.text)
            .padding(.vertical, Spacing.placeOptionVertical)
            .padding(.leading, option.isIndented ? Spacing.placeOptionIndent : Spacing.placeOptionHorizontal)
            .padding(.trailing, Spacing.placeOptionHorizontal)
            .background(isSelected ? palette.selectionBackground : .clear, in: shape)
            .overlay { shape.strokeBorder(isSelected ? palette.selectionBorder : .clear, lineWidth: Spacing.hairline) }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
    }
}
