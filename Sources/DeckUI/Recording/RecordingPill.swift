import DeckCore
import DeckState
import SwiftUI

public struct RecordingPill: View {
    private let recording: RecordingStore
    private let triggers: RecordingTriggers
    private let hotKey: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(recording: RecordingStore, triggers: RecordingTriggers, hotKey: String) {
        self.recording = recording
        self.triggers = triggers
        self.hotKey = hotKey
    }

    public var body: some View {
        ZStack { phaseContent }
            .animation(reduceMotion ? nil : Motion.easeOut(Motion.pillEnter), value: isShowing)
            .animation(reduceMotion ? nil : Motion.easeOut(Motion.pillChange), value: triggers.ending != nil)
    }

    private var isShowing: Bool {
        switch recording.phase {
        case .prompt, .recording: true
        case .idle, .processing, .ready, .failed: false
        }
    }

    private var entrance: AnyTransition {
        let insertion: AnyTransition = reduceMotion ? .opacity : .opacity.combined(with: .offset(y: -Metrics.pillDrop))
        return .asymmetric(insertion: insertion, removal: .identity)
    }

    @ViewBuilder private var phaseContent: some View {
        let palette = Palette.dark
        switch recording.phase {
        case let .prompt(event):
            capsule(trailing: Spacing.pillTrailing) {
                RecordDot(color: palette.record, pulses: true)
                titled(event.title, "started")
                PillHint(keys: [hotKey, "R"], text: "to record", tint: palette.recordText)
            }
            .accessibilityLabel("\(event.title) started. Press \(hotKey), then R, to record.")
            .transition(entrance)
        case let .recording(session):
            if let ending = triggers.ending {
                capsule(trailing: Spacing.pillTrailing, ending: ending) {
                    RecordDot(color: palette.warn)
                    PillCountdown(ending: ending)
                    PillHint(keys: [hotKey, "R"], text: "stop now", tint: palette.text)
                }
                .accessibilityLabel("\(RecordingText.ending(ending.reason)) Recording stops soon. Press \(hotKey), then R, to stop now.")
            } else {
                capsule(trailing: Spacing.pillLeading) {
                    RecordDot(color: palette.record)
                    Text(session.title).fontWeight(.semibold).lineLimit(1).frame(maxWidth: Metrics.pillTitleMax)
                    RecordingClock(store: recording).foregroundStyle(MeetingsPalette.dark.indicatorSubtle)
                }
                .accessibilityLabel("Recording \(session.title)")
            }
        case .idle, .processing, .ready, .failed:
            EmptyView()
        }
    }

    private func titled(_ title: String, _ rest: String) -> some View {
        HStack(spacing: Spacing.xs) {
            Text(title).fontWeight(.semibold).lineLimit(1).frame(maxWidth: Metrics.pillTitleMax)
            Text(rest).foregroundStyle(MeetingsPalette.dark.indicatorSubtle)
        }
    }

    private func capsule(
        trailing: CGFloat,
        ending: RecordingEnding? = nil,
        @ViewBuilder _ content: () -> some View
    ) -> some View {
        let colors = MeetingsPalette.dark
        return HStack(spacing: Spacing.xl) { content() }
            .padding(.leading, Spacing.pillLeading)
            .padding(.trailing, trailing)
            .frame(height: Metrics.pillHeight)
            .overlay(alignment: .bottom) {
                if let ending {
                    PillCountdownBar(ending: ending)
                }
            }
            .font(TypeScale.indicator)
            .foregroundStyle(colors.indicatorText)
            .fixedSize()
            .background(colors.indicatorBackground)
            .clipShape(Capsule())
            .overlay { Capsule().strokeBorder(colors.indicatorBorder, lineWidth: Spacing.hairline) }
            .shadow(color: colors.popoverShadow, radius: Metrics.pillShadowRadius, y: Metrics.pillShadowY)
            .environment(\.colorScheme, .dark)
            .accessibilityElement(children: .ignore)
    }
}
