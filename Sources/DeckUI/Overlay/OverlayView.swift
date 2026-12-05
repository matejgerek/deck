import DeckState
import SwiftUI

public struct OverlayView<Left: View, Centre: View, Right: View, Floating: View>: View {
    @Environment(\.colorScheme) private var scheme
    private let registry: CommandRegistry
    private let left: Left
    private let centre: Centre
    private let right: Right
    private let floating: Floating

    public init(
        registry: CommandRegistry,
        @ViewBuilder left: () -> Left,
        @ViewBuilder centre: () -> Centre,
        @ViewBuilder right: () -> Right,
        @ViewBuilder floating: () -> Floating
    ) {
        self.registry = registry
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
                left.frame(width: Metrics.leftColumn, alignment: .top).frame(maxHeight: .infinity, alignment: .top)
                centre.frame(width: Metrics.centreColumn, alignment: .top).frame(maxHeight: .infinity, alignment: .top)
                right.frame(width: Metrics.rightColumn, alignment: .top).frame(maxHeight: .infinity, alignment: .top)
            }
            .frame(maxHeight: Metrics.boardMaxHeight, alignment: .top)
            .padding(.top, top)
            .padding(.bottom, Metrics.overlayBottom)
            HintBar(registry: registry)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, Metrics.hintBottom)
            floating
        }
    }
}

extension OverlayView where Floating == EmptyView {
    public init(
        registry: CommandRegistry,
        @ViewBuilder left: () -> Left,
        @ViewBuilder centre: () -> Centre,
        @ViewBuilder right: () -> Right
    ) {
        self.init(registry: registry, left: left, centre: centre, right: right, floating: { EmptyView() })
    }
}
