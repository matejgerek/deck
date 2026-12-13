import DeckState
import DeckUI
import SwiftUI

@MainActor
enum OverlayContent {
    static func make(
        registry: CommandRegistry,
        focus: FocusModel,
        board: Board,
        meetings: MeetingsWiring,
        now: @escaping () -> Date,
        agent: AgentStore? = nil
    ) -> some View {
        OverlayView(registry: registry, focus: focus) {
            MeetingsColumn(store: meetings.meetings, panel: meetings.panel)
        } centre: {
            VStack(spacing: Spacing.centreGap) {
                ConsoleBar(store: meetings.palette, agent: agent)
                RecordingBar(store: meetings.recording, triggers: meetings.triggers) { meetings.review() }
                TodayCard(
                    store: board.today,
                    blockStarts: { board.schedule.blockStarts },
                    linkedTitle: { board.schedule.focusedBlockTitle }
                )
            }
        } right: {
            VStack(spacing: Spacing.xxl) {
                NowCard(schedule: board.schedule, today: board.today, joiner: meetings.joiner)
                ScheduleCard(store: board.schedule) { board.today.focusedTodoTitle }
            }
        } floating: {
            ZStack {
                DeferMenuView(store: board.today)
                DeadlineMenuView(store: board.today)
                TimeBlockMenuView(store: board.blocks)
                EventEditor(store: board.schedule)
                MeetingPanel(store: meetings.panel, now: now)
                MeetingDeleteConfirm(store: meetings.panel)
                SpeakerRenameCard(store: meetings.panel)
                CommandPalette(store: meetings.palette, now: now)
                PlacePickerView(store: board.places)
                VStack {
                    Spacer()
                    ToastView(actions: board.actions)
                }
            }
        }
        .environment(\.agent, agent)
    }
}
