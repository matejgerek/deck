import DeckCore
import DeckState
import SwiftUI

struct CalendarSettingsSection: View {
    var model: SettingsModel
    @Environment(\.openURL) private var openURL

    var body: some View {
        Section("Calendars") {
            switch model.calendars {
            case let .content(calendars), let .degraded(calendars, _):
                ForEach(calendars) { calendar in
                    Toggle(isOn: shown(calendar.id)) {
                        HStack(spacing: Spacing.m) {
                            Circle().fill(Color(calendar.color)).frame(width: Metrics.calendarSwatch, height: Metrics.calendarSwatch)
                            Text(calendar.title)
                            Text(calendar.source).foregroundStyle(.secondary)
                        }
                    }
                }
                Picker("Time blocks go to", selection: Bindable(model.settings).timeBlockCalendarID) {
                    Text("Choose a calendar").tag(CalendarID?.none)
                    ForEach(model.writableCalendars) { Text($0.title).tag(CalendarID?.some($0.id)) }
                }
            case let .empty(reason):
                Text(reason).foregroundStyle(.secondary)
            case let .unavailable(reason, fix):
                HStack {
                    Text(reason).foregroundStyle(.secondary)
                    Spacer()
                    if let fix, let url = fix.url {
                        Button(fix.title) { openURL(url) }
                    }
                }
            }
        }
    }

    private func shown(_ id: CalendarID) -> Binding<Bool> {
        Binding(
            get: { model.settings.isShown(id) },
            set: { model.setShown($0, calendar: id) }
        )
    }
}
