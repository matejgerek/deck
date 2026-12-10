import SwiftUI

struct JoinHintLine: View {
    @Environment(\.colorScheme) private var scheme
    let hint: JoinHint
    let join: () -> Void
    let joinAndRecord: () -> Void
    let stop: () -> Void

    var body: some View {
        let palette = Palette.current(scheme)
        HStack(spacing: Spacing.ringGap) {
            switch hint {
            case let .join(isSoon):
                item(key: "J", title: "Join", isLit: false, action: join)
                item(key: "⇧J", title: "Join & record", isLit: isSoon, action: joinAndRecord)
            case .recording:
                HStack(spacing: Spacing.s) {
                    Circle().fill(palette.record).frame(width: Metrics.nowDot, height: Metrics.nowDot)
                    Text("Recording")
                }
                .foregroundStyle(palette.text)
                item(key: "R", title: "Stop", isLit: false, action: stop)
            }
        }
        .font(TypeScale.caption)
        .padding(.top, Spacing.xxs)
    }

    private func item(key: String, title: String, isLit: Bool, action: @escaping () -> Void) -> some View {
        let palette = Palette.current(scheme)
        return Button(action: action) {
            HStack(spacing: Spacing.s) {
                if isLit {
                    Keycap(key, tint: palette.accent)
                } else {
                    Keycap(key)
                }
                Text(title)
            }
            .foregroundStyle(isLit ? palette.text : palette.text2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
