import SwiftUI

struct CheckBox: View {
    @Environment(\.colorScheme) private var scheme
    var isOn: Bool
    var action: () -> Void

    var body: some View {
        let palette = Palette.current(scheme)
        Button(action: action) {
            ZStack {
                Circle()
                    .strokeBorder(isOn ? palette.check : palette.checkbox, lineWidth: Metrics.checkboxStroke)
                    .background(Circle().fill(isOn ? palette.check : .clear))
                if isOn {
                    Image(systemName: "checkmark").font(TypeScale.checkmark).foregroundStyle(palette.checkInk)
                }
            }
            .frame(width: Metrics.checkbox, height: Metrics.checkbox)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .padding(.top, Spacing.hairline)
        .accessibilityLabel(isOn ? "Reopen to-do" : "Complete to-do")
    }
}
