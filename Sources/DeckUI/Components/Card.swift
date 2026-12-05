import SwiftUI

public struct Card<Accessory: View, Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    private let title: String
    private let accessory: Accessory
    private let content: Content

    public init(_ title: String, @ViewBuilder accessory: () -> Accessory, @ViewBuilder content: () -> Content) {
        self.title = title
        self.accessory = accessory()
        self.content = content()
    }

    public var body: some View {
        let palette = Palette.current(scheme)
        VStack(alignment: .leading, spacing: .zero) {
            HStack {
                Text(title).font(TypeScale.cardTitle).foregroundStyle(palette.text)
                Spacer()
                accessory.font(TypeScale.caption).foregroundStyle(palette.text3)
            }
            .padding(.horizontal, Spacing.l)
            .frame(height: Metrics.cardHeader)
            content
        }
        .padding(Spacing.m)
        .background(palette.card, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(palette.cardBorder, lineWidth: Spacing.hairline)
        }
        .shadow(color: palette.shadow, radius: Metrics.shadowRadius, y: Metrics.shadowY)
    }
}

extension Card where Accessory == EmptyView {
    public init(_ title: String, @ViewBuilder content: () -> Content) {
        self.init(title, accessory: { EmptyView() }, content: content)
    }
}
