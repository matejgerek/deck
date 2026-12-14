import SwiftUI

struct CheckBox: View {
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var isOn: Bool
    var action: () -> Void

    var body: some View {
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
        .keyframeAnimator(initialValue: CGFloat(1), trigger: isOn) { view, scale in
            view.scaleEffect(scale)
        } keyframes: { _ in
            KeyframeTrack {
                CubicKeyframe(isOn && !reduceMotion ? Metrics.checkPopHigh : 1, duration: Motion.checkPopRise)
                CubicKeyframe(CGFloat(1), duration: Motion.checkPopSettle)
            }
        }
        .padding(.top, Spacing.hairline)
        .accessibilityLabel(isOn ? "Reopen to-do" : "Complete to-do")
    }
}
