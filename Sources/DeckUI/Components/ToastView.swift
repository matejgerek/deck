import DeckState
import SwiftUI

public struct ToastView: View {
    @Environment(\.click) private var click
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let actions: ActionCenter

    public init(actions: ActionCenter) {
        self.actions = actions
    }

    public var body: some View {
        let palette = Palette.current(scheme)
        ZStack {
            if let toast = actions.toast {
                HStack(spacing: Spacing.xl) {
                    Text(toast.text).font(TypeScale.toast).lineLimit(1)
                    switch toast.action {
                    case .undo: action("Undo ⌘Z") { click("actions.undo") { actions.undo() } }
                    case .retry: action("Retry") { click("actions.retry") { actions.retry() } }
                    case nil: EmptyView()
                    }
                }
                .foregroundStyle(palette.primaryText)
                .padding(.vertical, Spacing.l)
                .padding(.horizontal, Spacing.toastHorizontal)
                .background(palette.primaryBackground, in: RoundedRectangle(cornerRadius: Radius.row, style: .continuous))
                .shadow(color: palette.shadow, radius: Metrics.shadowRadius, y: Metrics.shadowY)
                .transition(.opacity.combined(with: .offset(y: reduceMotion ? .zero : Metrics.toastRise)))
                .id(toast.id)
            }
        }
        .padding(.bottom, Metrics.toastBottom)
        .animation(Motion.easeOut(Motion.toastFade), value: actions.toast)
    }

    private func action(_ title: String, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Text(title).font(TypeScale.toastAction).underline()
        }
        .buttonStyle(.plain)
    }
}
