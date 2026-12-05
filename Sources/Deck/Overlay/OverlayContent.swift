import DeckState
import DeckUI
import SwiftUI

@MainActor
enum OverlayContent {
    static func make(registry: CommandRegistry, board: Board) -> some View {
        OverlayView(registry: registry) {
            Color.clear
        } centre: {
            TodayCard(store: board.today)
        } right: {
            VStack(spacing: Spacing.xxl) {
                NowCard(schedule: board.schedule, today: board.today)
                ScheduleCard(store: board.schedule)
            }
        } floating: {
            VStack {
                Spacer()
                ToastView(actions: board.actions)
            }
        }
    }
}
