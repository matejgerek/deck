import DeckState
import DeckUI
import SwiftUI

@MainActor
enum OverlayContent {
    static func make(registry: CommandRegistry, today: TodayStore, schedule: ScheduleStore) -> some View {
        OverlayView(registry: registry) {
            Color.clear
        } centre: {
            TodayCard(store: today)
        } right: {
            ScheduleCard(store: schedule)
        }
    }
}
