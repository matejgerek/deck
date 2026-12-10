import SwiftUI

public struct Card<Accessory: View, Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.columnFocus) private var columnFocus
    private let title: String
    private let isPrimary: Bool
    private let accessory: Accessory
    private let content: Content

    public init(
        _ title: String,
        isPrimary: Bool = false,
        @ViewBuilder accessory: () -> Accessory,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.isPrimary = isPrimary
        self.accessory = accessory()
        self.content = content()
    }

    public var body: some View {
        let palette = Palette.current(scheme)
        let isFocused = columnFocus == .focused
        let shape = RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
        VStack(alignment: .leading, spacing: .zero) {
            HStack(spacing: Spacing.m) {
                Text(title).font(TypeScale.cardTitle).foregroundStyle(palette.text)
                if isFocused, isPrimary {
                    Circle()
                        .fill(palette.accent)
                        .frame(width: Metrics.focusDot, height: Metrics.focusDot)
                        .accessibilityLabel("Focused")
                }
                Spacer()
                accessory.font(TypeScale.caption).foregroundStyle(palette.text3)
            }
            .padding(.horizontal, Spacing.l)
            .frame(height: Metrics.cardHeader)
            content
        }
        .padding(Spacing.m)
        .background(palette.card, in: shape)
        .overlay {
            shape.strokeBorder(
                isFocused ? palette.accent.opacity(Metrics.focusBorderOpacity) : palette.cardBorder,
                lineWidth: Spacing.hairline
            )
        }
        .background {
            if isFocused {
                RoundedRectangle(cornerRadius: Radius.card + Metrics.focusGlow, style: .continuous)
                    .strokeBorder(palette.accent.opacity(Metrics.focusGlowOpacity), lineWidth: Metrics.focusGlow)
                    .padding(-Metrics.focusGlow)
            }
        }
        .shadow(color: palette.shadow, radius: Metrics.shadowRadius, y: Metrics.shadowY)
        .animation(Motion.easeOut(Motion.columnFocus), value: isFocused)
    }
}

extension Card where Accessory == EmptyView {
    public init(_ title: String, isPrimary: Bool = false, @ViewBuilder content: () -> Content) {
        self.init(title, isPrimary: isPrimary, accessory: { EmptyView() }, content: content)
    }
}
