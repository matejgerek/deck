import DeckState
import SwiftUI

public struct PlaceIcon: View {
    @Environment(\.colorScheme) private var scheme
    private let kind: PlaceKind

    public init(_ kind: PlaceKind) {
        self.kind = kind
    }

    public var body: some View {
        let palette = Palette.current(scheme)
        let size = Metrics.placeIcon
        let stroke = Metrics.placeIconStroke
        Group {
            switch kind {
            case .project:
                Circle()
                    .inset(by: Metrics.placeIconInset)
                    .stroke(palette.accent, lineWidth: stroke)
            case .area:
                Canvas { context, _ in
                    let inset = Metrics.placeIconInset
                    let box = CGRect(x: inset, y: Metrics.placeAreaTop, width: size - inset * 2, height: Metrics.placeAreaHeight)
                    context.stroke(
                        Path(roundedRect: box, cornerRadius: Metrics.placeAreaCorner),
                        with: .color(palette.text2),
                        lineWidth: stroke
                    )
                    var lid = Path()
                    lid.move(to: CGPoint(x: Metrics.placeAreaLidInset, y: Metrics.placeAreaLid))
                    lid.addLine(to: CGPoint(x: size - Metrics.placeAreaLidInset, y: Metrics.placeAreaLid))
                    context.stroke(lid, with: .color(palette.text2), style: StrokeStyle(lineWidth: stroke, lineCap: .round))
                }
            case .none:
                Circle()
                    .inset(by: Metrics.placeIconInset)
                    .stroke(palette.text3, style: StrokeStyle(lineWidth: stroke, dash: Metrics.placeNoneDash))
            }
        }
        .frame(width: size, height: size)
    }
}
