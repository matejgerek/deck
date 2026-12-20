import SwiftUI

struct PanelTabButton: View {
    @Environment(\.colorScheme) private var scheme
    var title: String
    var isOn: Bool
    var showsKey: Bool
    var action: () -> Void

    var body: some View {
        let palette = Palette.current(scheme)
        Button(action: action) {
            HStack(spacing: Spacing.xs) {
                Text(title)
                if showsKey {
                    Keycap("T").accessibilityHidden(true)
                }
            }
            .font(TypeScale.tab)
            .foregroundStyle(isOn ? palette.text : palette.text2)
            .padding(.vertical, Spacing.m)
            .padding(.horizontal, Spacing.xxs)
            .overlay(alignment: .bottom) {
                Rectangle().fill(isOn ? palette.text : .clear).frame(height: Metrics.tabUnderline)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
