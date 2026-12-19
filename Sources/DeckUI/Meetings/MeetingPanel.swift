import DeckCore
import DeckState
import SwiftUI

public struct MeetingPanel: View {
    @Environment(\.click) private var click
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let store: MeetingPanelStore
    private let now: () -> Date

    public init(store: MeetingPanelStore, now: @escaping () -> Date = { Date() }) {
        self.store = store
        self.now = now
    }

    public var body: some View {
        if store.isOpen, let detail = store.detail {
            panel(detail, now: now())
        }
    }

    private func panel(_ detail: MeetingDetail, now: Date) -> some View {
        let palette = Palette.current(scheme)
        return VStack(alignment: .leading, spacing: .zero) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(detail.meeting.title).font(TypeScale.panelTitle).foregroundStyle(palette.text)
                    Text(MeetingFormat.panelMeta(detail.meeting, now: now))
                        .font(TypeScale.panelMeta)
                        .foregroundStyle(palette.text2)
                        .lineLimit(1)
                        .help(detail.meeting.people.joined(separator: ", "))
                    if let cost = detail.cost.flatMap({ CostFormat.meeting($0) }) {
                        Text(cost)
                            .font(TypeScale.panelMeta)
                            .foregroundStyle(palette.text3)
                            .help(CostFormat.note)
                    }
                }
                Spacer(minLength: .zero)
                HStack(spacing: Spacing.m) {
                    if store.hasSummary {
                        MeetingButton(title: store.justCopiedSummary ? "Copied" : "Copy summary", key: "⌥⌘C") {
                            click("panel.copySummary") { store.copySummary() }
                        }
                    }
                    if store.hasTranscript {
                        MeetingButton(title: store.justCopied ? "Copied" : "Copy transcript", key: "⌘⇧C") {
                            click("panel.copyTranscript") { store.copyTranscript() }
                        }
                    }
                    MeetingButton(title: "Close", key: "esc") { click("panel.close") { store.close() } }
                }
            }
            .padding(.top, Spacing.panelTop)
            .padding(.horizontal, Spacing.panelHorizontal)
            .padding(.bottom, Spacing.panelSplitTop)
            Rectangle().fill(palette.divider).frame(height: Spacing.hairline)
            HStack(spacing: .zero) {
                main(detail)
                Rectangle().fill(palette.divider).frame(width: Spacing.hairline)
                aside(detail, now: now)
                    .frame(width: Metrics.panelAside)
            }
        }
        .frame(width: Metrics.panelWidth, height: Metrics.panelHeight, alignment: .top)
        .modifier(PopoverBox())
        .modifier(ModalBackdrop { click("panel.close") { store.close() } })
    }

    private func main(_ detail: MeetingDetail) -> some View {
        VStack(spacing: .zero) {
            if store.isFinding {
                TranscriptFindBar(store: store)
                    .padding(.top, Spacing.l)
                    .padding(.horizontal, Spacing.panelHorizontal)
            }
            ScrollViewReader { reader in
                scroller(detail)
                    .onChange(of: store.highlightedLine) { _, line in scroll(to: line, with: reader) }
                    .onChange(of: store.currentMatch) { _, line in scroll(to: line, with: reader) }
            }
        }
    }

    private func scroll(to line: Int?, with reader: ScrollViewProxy) {
        guard let line else { return }
        Task { @MainActor in
            await Task.yield()
            reader.scrollTo(line, anchor: .center)
        }
    }

    private func scroller(_ detail: MeetingDetail) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xxl) {
                if detail.meeting.state == .ready {
                    HStack(spacing: Spacing.tabGap) {
                        PanelTabButton(title: "Summary", isOn: store.tab == .summary, showsKey: store.tab == .transcript) {
                            click("panel.tab") { store.show(.summary) }
                        }
                        if store.hasTranscript {
                            PanelTabButton(title: "Transcript", isOn: store.tab == .transcript, showsKey: store.tab == .summary) {
                                click("panel.tab") { store.show(.transcript) }
                            }
                        }
                        Spacer(minLength: .zero)
                        if store.canFind, !store.isFinding {
                            Button { click("panel.find") { store.openFind() } } label: {
                                HStack(spacing: Spacing.xs) {
                                    Text("Find")
                                    Keycap("⌘F")
                                }
                                .font(TypeScale.compactButton)
                                .foregroundStyle(Palette.current(scheme).text2)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .help("Find in the transcript")
                        }
                    }
                    if let problem = store.problem {
                        Text(problem).font(TypeScale.note).foregroundStyle(Palette.current(scheme).warn)
                    }
                    switch store.tab {
                    case .summary:
                        if let summary = detail.summary {
                            SummaryList(summary: summary)
                        }
                    case .transcript:
                        if let transcript = detail.transcript {
                            TranscriptList(transcript: transcript, store: store)
                        }
                    }
                } else {
                    PipelineProgress(state: detail.meeting.state) { click("panel.retry") { store.retry() } }
                        .padding(.top, Spacing.l)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Spacing.l)
            .padding(.horizontal, Spacing.panelHorizontal)
            .animation(reduceMotion ? nil : Motion.easeOut(Motion.processingDone), value: detail.meeting.state == .ready)
        }
        .scrollIndicators(.never)
        .id(detail.meeting.id)
    }

    private func aside(_ detail: MeetingDetail, now: Date) -> some View {
        let palette = Palette.current(scheme)
        let selected = store.selectedSuggestion?.id
        return ScrollView {
            VStack(alignment: .leading, spacing: Spacing.m) {
                HStack {
                    Text(detail.suggestions.isEmpty ? "Suggested to-dos" : "Suggested to-dos · \(store.pendingCount) left")
                        .font(TypeScale.asideTitle)
                    Spacer(minLength: .zero)
                    if store.pendingCount > 0 {
                        MeetingButton(title: "Add all", key: "⇧A", height: Metrics.panelButton) { click("panel.addAll") { store.addAll() } }
                    }
                }
                .padding(.horizontal, Spacing.xxs)
                .padding(.bottom, Spacing.xs)
                if let failure = store.meetings.failure {
                    FailureLine(text: failure) { store.meetings.retry() }
                }
                if detail.suggestions.isEmpty {
                    Text(emptyText(detail.meeting.state))
                        .font(TypeScale.body)
                        .foregroundStyle(palette.text2)
                        .padding(.horizontal, Spacing.xxs)
                }
                ForEach(detail.suggestions) { suggestion in
                    PanelSuggestionRow(
                        suggestion: suggestion,
                        display: store.meetings.display(suggestion),
                        now: now,
                        isSelected: suggestion.id == selected,
                        place: store.meetings.chosenPlaces[suggestion.id],
                        onAdd: { click("panel.add") { store.add(suggestion) } },
                        onSkip: { click("panel.skip") { store.skip(suggestion) } }
                    )
                }
            }
            .padding(Spacing.xxl)
        }
        .scrollIndicators(.never)
    }

    private func emptyText(_ state: MeetingState) -> String {
        switch state {
        case .ready: "Nothing to follow up from this meeting."
        case .recording, .queued, .processing: "Suggested to-dos appear when the summary is ready."
        case .failed: "Suggested to-dos appear after a successful retry."
        }
    }
}
