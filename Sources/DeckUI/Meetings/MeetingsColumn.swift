import DeckCore
import DeckState
import SwiftUI

public struct MeetingsColumn: View {
    @Environment(\.click) private var click
    @Environment(\.colorScheme) private var scheme
    private let store: MeetingsStore
    private let panel: MeetingPanelStore

    public init(store: MeetingsStore, panel: MeetingPanelStore) {
        self.store = store
        self.panel = panel
    }

    public var body: some View {
        let groups = store.groups
        let pending = groups.reduce(0) { $0 + $1.pending }
        Card("From meetings", isPrimary: true) {
            if pending > 0 {
                Text("\(pending) suggested")
            }
        } content: {
            switch store.state {
            case let .content(digest):
                content(digest, groups: groups)
            case let .degraded(digest, reason):
                CardMessage(text: reason)
                content(digest, groups: groups)
            case let .empty(reason):
                CardMessage(text: reason)
                olderHint
            case let .unavailable(reason, fix):
                CardMessage(text: reason, fix: fix) { click("board.refresh") { store.reload() } }
            }
        }
    }

    private func content(_ digest: MeetingsDigest, groups: [SuggestionGroup]) -> some View {
        let selected = store.cursorRow(among: groups)
        return ScrollViewReader { proxy in
            FitScrollView {
                list(digest, groups: groups, selected: selected)
            }
            .onChange(of: store.isFocused ? selected : nil) { _, row in
                guard let row else { return }
                proxy.scrollTo(row)
            }
        }
    }

    private func list(_ digest: MeetingsDigest, groups: [SuggestionGroup], selected: MeetingsColumnRow?) -> some View {
        let palette = Palette.current(scheme)
        return VStack(alignment: .leading, spacing: .zero) {
            if let failure = store.failure {
                FailureLine(text: failure) { click("meetings.retry") { store.retry() } }
            }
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
                .animation(Motion.easeOut(Motion.suggestionFade), value: groups.map(\.suggestions))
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
                        click("panel.open") {
                            store.select(.recent(meeting.id))
                            panel.open(meeting, via: .column)
                        }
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
            onToggle: { click("meetings.toggle") { store.toggle(group.id) } },
            onAddAll: { click("meetings.addAll") { store.addAll(from: group.meeting, suggestions: group.suggestions) } }
        )
        .id(MeetingsColumnRow.group(group.id))
        if group.isExpanded {
            ForEach(group.suggestions) { suggestion in
                SuggestionRow(
                    suggestion: suggestion,
                    display: store.display(suggestion),
                    now: now,
                    isSelected: selected == .suggestion(group.id, suggestion.id),
                    place: store.chosenPlaces[suggestion.id],
                    onAdd: { click("meetings.add") { store.add(suggestion, from: group.meeting) } },
                    onSkip: { click("meetings.skip") { store.skip(suggestion, from: group.meeting) } }
                )
                .id(MeetingsColumnRow.suggestion(group.id, suggestion.id))
                .agentRing(store.index(of: suggestion.id, in: group.id).map { ActivityTarget.suggestion($0, of: group.id) })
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
