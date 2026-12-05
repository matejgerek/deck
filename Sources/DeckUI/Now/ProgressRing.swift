import SwiftUI

struct ProgressRing: View {
    @Environment(\.colorScheme) private var scheme
    let progress: Double
    let color: Color
    let number: String
    let unit: String

    var body: some View {
        let palette = Palette.current(scheme)
        ZStack {
            Circle()
                .inset(by: Metrics.ringStroke / 2)
                .stroke(palette.divider, lineWidth: Metrics.ringStroke)
            if progress > .zero {
                Circle()
                    .inset(by: Metrics.ringStroke / 2)
                    .trim(from: .zero, to: max(Metrics.ringMinimum, progress))
                    .stroke(color, style: StrokeStyle(lineWidth: Metrics.ringStroke, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            VStack(spacing: Spacing.hairline) {
                Text(number).font(TypeScale.ringNumber).foregroundStyle(palette.text)
                Text(unit).font(TypeScale.ringUnit).foregroundStyle(palette.text2)
            }
        }
        .frame(width: Metrics.ring, height: Metrics.ring)
        .accessibilityElement(children: .combine)
    }
}
