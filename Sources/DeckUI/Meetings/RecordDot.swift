import SwiftUI

struct RecordDot: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var color: Color
    var pulses = false

    var body: some View {
        if pulses && !reduceMotion {
            TimelineView(.animation(minimumInterval: Motion.pulseFrame)) { context in
                dot.opacity(Motion.pulse(at: context.date, low: Metrics.pulseLow))
            }
        } else {
            dot
        }
    }

    private var dot: some View {
        Circle()
            .fill(color)
            .frame(width: Metrics.recordDot, height: Metrics.recordDot)
    }
}
