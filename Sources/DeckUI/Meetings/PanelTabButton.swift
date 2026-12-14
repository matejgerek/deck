import SwiftUI

struct PanelTabButton: View {
    @Environment(\.palette) private var palette
    var title: String
    var isOn: Bool
    var showsKey: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.xs) {
                Text(title)
                if showsKey {
                    Keycap("T")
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
    }
}
