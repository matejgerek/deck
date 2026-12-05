import DeckCore
import SwiftUI

struct EventRow: View {
    @Environment(\.colorScheme) private var scheme
    var event: CalendarEvent
    var color: Color
    var now: Date

    var body: some View {
        let palette = Palette.current(scheme)
        let isNow = event.start <= now && now < event.end
        Row(isHighlighted: isNow, spacing: Spacing.l) {
            RoundedRectangle(cornerRadius: Radius.bar)
                .fill(color)
                .frame(width: Metrics.calendarBar)
            Text(event.isAllDay ? "all day" : DeckFormat.time(event.start))
                .font(TypeScale.time)
                .foregroundStyle(palette.text2)
                .frame(width: Metrics.timeColumn, alignment: .leading)
                .padding(.top, Spacing.hairline)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(event.title).font(TypeScale.eventTitle)
                Text(details).font(TypeScale.meta).foregroundStyle(palette.text2)
            }
            Spacer(minLength: .zero)
            if isNow {
                Text("now")
                    .font(TypeScale.meta)
                    .foregroundStyle(palette.checkInk)
                    .padding(.horizontal, Spacing.tagHorizontal)
                    .padding(.vertical, Spacing.xxs)
                    .background(palette.record, in: Capsule())
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .opacity(event.end <= now ? Metrics.pastOpacity : 1)
    }

    private var details: String {
        var parts: [String] = []
        if !event.isAllDay { parts.append(DeckFormat.length(from: event.start, to: event.end)) }
        let people = event.attendees.filter { !$0.isMe }.map(\.name)
        if !people.isEmpty { parts.append(people.joined(separator: ", ")) }
        if let location = event.location { parts.append(location) }
        return parts.joined(separator: " · ")
    }
}
