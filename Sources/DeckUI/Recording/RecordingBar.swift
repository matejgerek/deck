import DeckCore
import DeckState
import SwiftUI

public struct RecordingBar: View {
    @Environment(\.colorScheme) private var scheme
    private let store: RecordingStore
    private let triggers: RecordingTriggers
    private let onReview: () -> Void

    public init(store: RecordingStore, triggers: RecordingTriggers, onReview: @escaping () -> Void = {}) {
        self.store = store
        self.triggers = triggers
        self.onReview = onReview
    }

    public var body: some View {
        if store.phase != .idle {
            HStack(spacing: Spacing.xl) {
                content(Palette.current(scheme))
            }
            .padding(.vertical, Spacing.l)
            .padding(.horizontal, Spacing.barHorizontal)
            .frame(maxWidth: .infinity, minHeight: Metrics.recordingBarHeight, alignment: .leading)
            .modifier(DeckBox())
        }
    }

    @ViewBuilder
    private func content(_ palette: Palette) -> some View {
        switch store.phase {
        case .idle:
            EmptyView()
        case let .prompt(event):
            RecordDot(color: palette.record, pulses: true)
            line(event.title, " is starting. Record mic and system audio?")
            MeetingButton(title: "Record", key: "R", style: .record) { store.record() }
            MeetingButton(title: "Skip", key: "esc") { store.skipPrompt() }
        case let .recording(session):
            RecordDot(color: palette.record, pulses: true)
            Text(session.title).font(TypeScale.recordingTitle).foregroundStyle(palette.text).lineLimit(1)
            if let ending = triggers.ending {
                PillCountdown(ending: ending, subtle: palette.text2).font(TypeScale.note).foregroundStyle(palette.warn).lineLimit(1)
                Spacer(minLength: Spacing.m)
                MeetingButton(title: "Keep recording", key: "esc") { triggers.keepRecording() }
                MeetingButton(title: "Stop now", key: "R") { triggers.stopNow() }
            } else {
                if let warning = store.warning {
                    Text(RecordingText.warning(warning)).font(TypeScale.note).foregroundStyle(palette.warn).lineLimit(1)
                }
                LevelBars(levels: store.levels).frame(maxWidth: .infinity, alignment: .leading)
                Text(MeetingFormat.clock(store.status.elapsed)).font(TypeScale.elapsed).foregroundStyle(palette.text)
                MeetingButton(title: "Stop", key: "R") { store.stop() }
            }
        case let .processing(session, step):
            RecordDot(color: palette.warn)
            line(session.title, " · \(MeetingFormat.step(step))…")
            Text(MeetingFormat.clock(session.length)).font(TypeScale.caption).foregroundStyle(palette.text3)
        case let .ready(session, suggestions):
            RecordDot(color: palette.ok)
            line(session.title, " summary is ready · \(RecordingText.suggestions(suggestions))")
            MeetingButton(title: "Review V", style: .primary, action: onReview)
        case let .failed(session, failure):
            RecordDot(color: palette.record)
            line(session.title, " · \(RecordingText.failure(failure))")
            MeetingButton(title: "Retry", key: "⇧R") { store.retry() }
        }
    }

    private func line(_ title: String, _ rest: String) -> some View {
        Text("\(Text(title).fontWeight(.semibold))\(rest)")
            .font(TypeScale.recordingBody)
            .foregroundStyle(Palette.current(scheme).text)
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
