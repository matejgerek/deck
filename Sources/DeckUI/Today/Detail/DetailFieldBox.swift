import SwiftUI

struct DetailFieldBox<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    let isRinged: Bool
    var isCombined = false
    var action: () -> Void = {}
    @ViewBuilder let content: Content

    var body: some View {
        let palette = Palette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.field, style: .continuous)
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Spacing.fieldVertical)
            .padding(.horizontal, Spacing.fieldHorizontal)
            .background(isRinged ? palette.accent.opacity(Metrics.fieldTint) : .clear, in: shape)
            .overlay { shape.strokeBorder(isRinged ? palette.selectionBorder : .clear, lineWidth: Spacing.hairline) }
            .contentShape(shape)
            .onTapGesture(perform: action)
            .accessibilityElement(children: isCombined ? .combine : .contain)
            .accessibilityAddTraits(isCombined ? .isButton : [])
            .accessibilityAddTraits(isRinged ? .isSelected : [])
            .accessibilityAction(.default, action)
    }
}
