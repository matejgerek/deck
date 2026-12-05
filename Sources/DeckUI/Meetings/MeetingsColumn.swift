import DeckCore
import DeckState
import SwiftUI

public struct MeetingsColumn: View {
    @Environment(\.colorScheme) private var scheme
    private let store: MeetingsStore
    private let panel: MeetingPanelStore

    public init(store: MeetingsStore, panel: MeetingPanelStore) {
        self.store = store
        self.panel = panel
    }

    public var body: some View {
        Card("From meetings") {
            if store.pendingTotal > 0 {
                Text("\(store.pendingTotal) suggested")
            }
        } content: {
            switch store.state {
            case let .content(digest):
                content(digest)
            case let .degraded(digest, reason):
                CardMessage(text: reason)
                content(digest)
            case let .empty(reason):
                CardMessage(text: reason)
                olderHint
            case let .unavailable(reason, fix):
                CardMessage(text: reason, fix: fix) { store.reload() }
            }
        }
    }

    private func content(_ digest: MeetingsDigest) -> some View {
        ViewThatFits(in: .vertical) {
            list(digest)
            ScrollViewReader { proxy in
                ScrollView {
                    list(digest)
                }
                .scrollIndicators(.never)
                .onChange(of: store.selectedRow) { _, row in
                    guard let row else { return }
                    withAnimation(.easeOut(duration: Motion.selection)) { proxy.scrollTo(row) }
                }
            }
        }
    }

    private func list(_ digest: MeetingsDigest) -> some View {
        let palette = Palette.current(scheme)
        let selected = store.selectedRow
        return VStack(alignment: .leading, spacing: .zero) {
            if let failure = store.failure {
                FailureLine(text: failure) { store.retry() }
            }
            let groups = store.groups
            if groups.isEmpty {
                Text(store.emptyText)
                    .font(TypeScale.body)
                    .foregroundStyle(palette.text2)
                    .padding(.horizontal, Spacing.l)
                    .padding(.top, Spacing.xxs)
                    .padding(.bottom, Spacing.m)
            } else {
                VStack(alignment: .leading, spacing: Spacing.s) {
                    ForEach(groups) { group in
                        groupView(group, now: digest.now, selected: selected)
                    }
                }
                .padding(.horizontal, Spacing.xs)
                .padding(.top, Spacing.xxs)
                .padding(.bottom, Spacing.s)
                .animation(.easeOut(duration: Motion.suggestionFade), value: groups)
            }
            if !store.recent.isEmpty {
                Text("RECENT RECORDINGS")
                    .font(TypeScale.label)
                    .tracking(TypeScale.labelTracking)
                    .foregroundStyle(palette.text3)
                    .padding(.horizontal, Spacing.l)
                    .frame(height: Metrics.recentHeader)
                ForEach(store.recent) { meeting in
                    RecentMeetingRow(meeting: meeting, now: digest.now, isSelected: selected == .recent(meeting.id)) {
                        store.select(.recent(meeting.id))
                        panel.open(meeting)
                    }
                    .id(MeetingsColumnRow.recent(meeting.id))
                }
            }
            olderHint
        }
    }

    @ViewBuilder
    private func groupView(_ group: SuggestionGroup, now: Date, selected: MeetingsColumnRow?) -> some View {
        SuggestionGroupHeader(
            group: group,
            now: now,
            isSelected: selected == .group(group.id),
            onToggle: { store.toggle(group.id) },
            onAddAll: { store.addAll(from: group.meeting, suggestions: group.suggestions) }
        )
        .id(MeetingsColumnRow.group(group.id))
        if group.isExpanded {
            ForEach(group.suggestions) { suggestion in
                SuggestionRow(
                    suggestion: suggestion,
                    display: store.display(suggestion),
                    now: now,
                    isSelected: selected == .suggestion(group.id, suggestion.id),
                    onAdd: { store.add(suggestion, from: group.meeting) },
                    onSkip: { store.skip(suggestion, from: group.meeting) }
                )
                .id(MeetingsColumnRow.suggestion(group.id, suggestion.id))
                .transition(.opacity)
            }
        }
    }

    private var olderHint: some View {
        Text("Older meetings: search in ⌘K")
            .font(TypeScale.note)
            .foregroundStyle(Palette.current(scheme).text3)
            .padding(.horizontal, Spacing.l)
            .padding(.top, Spacing.m)
            .padding(.bottom, Spacing.xs)
    }
}
