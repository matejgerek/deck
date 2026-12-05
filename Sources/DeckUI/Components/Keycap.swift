import SwiftUI

public struct Keycap: View {
    @Environment(\.colorScheme) private var scheme
    private let key: String

    public init(_ key: String) {
        self.key = key
    }

    public var body: some View {
        let palette = Palette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.keycap, style: .continuous)
        Text(key)
            .font(TypeScale.keycap)
            .foregroundStyle(palette.keycapText)
            .padding(.horizontal, Spacing.keycapHorizontal)
            .frame(minWidth: Metrics.keycapMinWidth, minHeight: Metrics.keycapHeight)
            .background(palette.keycapBackground, in: shape)
            .overlay { shape.strokeBorder(palette.keycapBorder, lineWidth: Spacing.hairline) }
    }
}
