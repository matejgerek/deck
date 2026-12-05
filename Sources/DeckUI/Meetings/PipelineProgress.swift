import DeckCore
import SwiftUI

struct PipelineProgress: View {
    @Environment(\.colorScheme) private var scheme
    var state: MeetingState
    var onRetry: () -> Void

    var body: some View {
        let palette = Palette.current(scheme)
        VStack(alignment: .leading, spacing: Spacing.xl) {
            Text(headline).font(TypeScale.summary).foregroundStyle(palette.text)
            ForEach(PipelineStep.allCases, id: \.self) { step in
                HStack(spacing: Spacing.l) {
                    mark(for: step, palette: palette)
                    Text(MeetingFormat.step(step))
                }
                .font(TypeScale.body)
                .foregroundStyle(color(for: step, palette: palette))
            }
            if case let .failed(_, reason) = state {
                Text(reason).font(TypeScale.body).foregroundStyle(palette.warn)
                MeetingButton(title: "Retry", key: "⇧R", action: onRetry)
            }
        }
    }

    private var headline: String {
        switch state {
        case .recording: "Recording. The transcript and summary appear after you stop."
        case .queued: "Waiting to continue. Deck retries on its own, or press ⇧R to retry now."
        case .processing: "Working on the transcript and summary."
        case .failed: "Processing stopped before the summary was ready."
        case .ready: ""
        }
    }

    private func phase(of step: PipelineStep) -> StepPhase {
        let order = PipelineStep.allCases
        let index = order.firstIndex(of: step) ?? 0
        switch state {
        case .recording: return .waiting
        case .ready: return .done
        case let .queued(current), let .processing(current):
            let now = order.firstIndex(of: current) ?? 0
            return index < now ? .done : index == now ? .active : .waiting
        case let .failed(current, _):
            let now = order.firstIndex(of: current) ?? 0
            return index < now ? .done : index == now ? .failed : .waiting
        }
    }

    private func mark(for step: PipelineStep, palette: Palette) -> some View {
        let phase = phase(of: step)
        return Group {
            switch phase {
            case .done: Text("✓").foregroundStyle(palette.ok)
            case .active: RecordDot(color: palette.warn, pulses: true)
            case .failed: Text("!").foregroundStyle(palette.warn)
            case .waiting: Text("○").foregroundStyle(palette.text3)
            }
        }
        .frame(width: Metrics.chevron)
    }

    private func color(for step: PipelineStep, palette: Palette) -> Color {
        switch phase(of: step) {
        case .done: palette.text2
        case .active, .failed: palette.text
        case .waiting: palette.text3
        }
    }
}
