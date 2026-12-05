import DeckState
import SwiftUI

public struct RecordingIndicator: View {
    @Environment(\.colorScheme) private var scheme
    private let store: RecordingStore
    private let onOpen: () -> Void

    public init(store: RecordingStore, onOpen: @escaping () -> Void = {}) {
        self.store = store
        self.onOpen = onOpen
    }

    public var body: some View {
        if store.isBusy {
            let palette = Palette.current(scheme)
            let colors = MeetingsPalette.current(scheme)
            Button(action: onOpen) {
                HStack(spacing: Spacing.l) {
                    content(palette, colors)
                }
                .font(TypeScale.indicator)
                .foregroundStyle(colors.indicatorText)
                .padding(.leading, Spacing.indicatorLeading)
                .padding(.trailing, Spacing.indicatorTrailing)
                .frame(height: Metrics.indicatorHeight)
                .background(colors.indicatorBackground, in: Capsule())
                .overlay { Capsule().strokeBorder(colors.indicatorBorder, lineWidth: Spacing.hairline) }
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Recording indicator, open Deck")
        }
    }

    @ViewBuilder
    private func content(_ palette: Palette, _ colors: MeetingsPalette) -> some View {
        switch store.phase {
        case let .recording(session):
            RecordDot(color: palette.record, pulses: true)
            Text(session.title).lineLimit(1)
            Text(MeetingFormat.clock(store.status.elapsed)).foregroundStyle(colors.indicatorSubtle)
        case let .processing(_, step):
            RecordDot(color: Palette.dark.warn)
            Text("Processing · \(MeetingFormat.step(step))").lineLimit(1)
        case .idle, .prompt, .ready, .failed:
            EmptyView()
        }
    }
}
