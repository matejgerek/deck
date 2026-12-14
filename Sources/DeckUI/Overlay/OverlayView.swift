import DeckState
import SwiftUI

public struct OverlayView<Left: View, Centre: View, Right: View, Floating: View>: View {
    @Environment(\.colorScheme) private var scheme
    private let registry: CommandRegistry
    private let focus: FocusModel
    private let left: Left
    private let centre: Centre
    private let right: Right
    private let floating: Floating

    public init(
        registry: CommandRegistry,
        focus: FocusModel,
        @ViewBuilder left: () -> Left,
        @ViewBuilder centre: () -> Centre,
        @ViewBuilder right: () -> Right,
        @ViewBuilder floating: () -> Floating
    ) {
        self.registry = registry
        self.focus = focus
        self.left = left()
        self.centre = centre()
        self.right = right()
        self.floating = floating()
    }

    public var body: some View {
        GeometryReader { proxy in
            let top = max(Metrics.overlayTop, (proxy.size.height * Metrics.overlayTopShare).rounded())
            board(top: top).environment(\.overlayTop, top)
        }
    }

    private func board(top: CGFloat) -> some View {
        let palette = Palette.current(scheme)
        return ZStack(alignment: .top) {
            Rectangle().fill(.ultraThinMaterial).overlay(palette.scrim).ignoresSafeArea()
            HStack(alignment: .top, spacing: Spacing.columnGap) {
                column(left, area: .meetings, width: Metrics.leftColumn)
                column(centre, area: .today, width: Metrics.centreColumn)
                column(right, area: .schedule, width: Metrics.rightColumn)
            }
            .frame(maxHeight: Metrics.boardMaxHeight, alignment: .top)
            .padding(.top, top)
            .padding(.bottom, Metrics.overlayBottom)
            HintBar(registry: registry)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, Metrics.hintBottom)
            floating
        }
        .environment(\.palette, palette)
        .environment(\.click, ClickRouter(registry: registry))
    }

    private func column(_ content: some View, area: FocusArea, width: CGFloat) -> some View {
        let state: ColumnFocus = focus.area == area ? .focused : .unfocused
        return content
            .environment(\.columnFocus, state)
            .opacity(state == .unfocused ? Metrics.unfocusedColumnOpacity : 1)
            .animation(Motion.easeOut(Motion.columnFocus), value: state)
            .frame(width: width, alignment: .top)
            .frame(maxHeight: .infinity, alignment: .top)
    }
}
