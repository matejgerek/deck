import SwiftUI

struct DaySwitch: View {
    @Environment(\.colorScheme) private var scheme
    let showsTomorrow: Bool
    let pick: (Bool) -> Void

    var body: some View {
        let palette = Palette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.segment, style: .continuous)
        HStack(spacing: Spacing.xxs) {
            segment("Today", isOn: !showsTomorrow) { pick(false) }
            segment("Tomorrow", isOn: showsTomorrow) { pick(true) }
        }
        .padding(Spacing.xxs)
        .background(palette.inputBackground, in: shape)
        .overlay { shape.strokeBorder(palette.cardBorder, lineWidth: Spacing.hairline) }
    }

    private func segment(_ title: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        let palette = Palette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.segmentInner, style: .continuous)
        return Button(action: action) {
            Text(title)
                .font(TypeScale.segment)
                .foregroundStyle(isOn ? palette.text : palette.text3)
                .padding(.horizontal, Spacing.m)
                .frame(height: Metrics.segmentHeight)
                .background(isOn ? palette.buttonBackground : .clear, in: shape)
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
