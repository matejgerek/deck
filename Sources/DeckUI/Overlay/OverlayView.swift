import DeckState
import SwiftUI

public struct OverlayView: View {
    @Environment(\.colorScheme) private var scheme
    private let today: TodayStore
    private let schedule: ScheduleStore

    public init(today: TodayStore, schedule: ScheduleStore) {
        self.today = today
        self.schedule = schedule
    }

    public var body: some View {
        let palette = Palette.current(scheme)
        ZStack(alignment: .top) {
            Rectangle().fill(.ultraThinMaterial).overlay(palette.scrim).ignoresSafeArea()
            HStack(alignment: .top, spacing: Spacing.columnGap) {
                Color.clear.frame(width: Metrics.leftColumn)
                TodayCard(store: today)
                    .frame(width: Metrics.centreColumn, alignment: .top)
                ScheduleCard(store: schedule)
                    .frame(width: Metrics.rightColumn, alignment: .top)
            }
            .fixedSize(horizontal: false, vertical: false)
            .padding(.top, Metrics.overlayTop)
            .padding(.bottom, Metrics.overlayBottom)
            VStack {
                Spacer()
                HStack(spacing: Spacing.s) {
                    Keycap("esc")
                    Text("Hide Deck")
                }
                .font(TypeScale.caption)
                .foregroundStyle(palette.hintText)
                .padding(.bottom, Spacing.gap)
            }
        }
    }
}
