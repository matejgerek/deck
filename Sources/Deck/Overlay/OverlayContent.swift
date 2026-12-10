import DeckState
import DeckUI
import SwiftUI

@MainActor
enum OverlayContent {
    static func make(registry: CommandRegistry, board: Board, meetings: MeetingsWiring, now: @escaping () -> Date) -> some View {
        OverlayView(registry: registry) {
            MeetingsColumn(store: meetings.meetings, panel: meetings.panel)
        } centre: {
            VStack(spacing: Spacing.centreGap) {
                ConsoleBar(store: meetings.palette)
                RecordingBar(store: meetings.recording, triggers: meetings.triggers) { meetings.review() }
                TodayCard(store: board.today) { board.schedule.blockStart(for: $0.todo.title) }
            }
        } right: {
            VStack(spacing: Spacing.xxl) {
                NowCard(schedule: board.schedule, today: board.today)
                ScheduleCard(store: board.schedule)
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
                VStack {
                    Spacer()
                    ToastView(actions: board.actions)
                }
            }
        }
    }
}
