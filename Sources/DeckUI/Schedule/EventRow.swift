import DeckCore
import DeckState
import SwiftUI

struct EventRow: View {
    @Environment(\.colorScheme) private var scheme
    let entry: ScheduleEntry
    let isSelected: Bool

    var body: some View {
        let palette = Palette.current(scheme)
        let event = entry.event
        Row(isSelected: isSelected, isHighlighted: entry.phase == .now, spacing: Spacing.l) {
            RoundedRectangle(cornerRadius: Radius.bar)
                .fill(entry.color.map { Color($0) } ?? palette.text3)
                .frame(width: Metrics.calendarBar)
            Text(event.isAllDay ? "all day" : DeckFormat.time(event.start))
                .font(TypeScale.time)
                .foregroundStyle(palette.text2)
                .frame(width: DeckFormat.timeColumn, alignment: .leading)
                .padding(.top, Spacing.hairline)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(event.title)
                    .font(TypeScale.eventTitle)
                    .strikethrough(entry.isDeclined)
                details(palette)
            }
            Spacer(minLength: .zero)
            pill(palette)
        }
        .fixedSize(horizontal: false, vertical: true)
        .opacity(entry.phase == .past || entry.isDeclined ? Metrics.pastOpacity : 1)
        .agentRing(.event(event.id))
        .accessibilityElement(children: .combine)
    }

    private func details(_ palette: Palette) -> some View {
        Text("\(Text(detailText))\(Text(rsvpText).foregroundStyle(entry.isTentative ? palette.warn : palette.text2))")
        .font(TypeScale.meta)
        .foregroundStyle(palette.text2)
        .lineLimit(1)
    }

    @ViewBuilder
    private func pill(_ palette: Palette) -> some View {
        if entry.phase == .now, !entry.isDeclined {
            Pill(text: "now", foreground: palette.checkInk, background: palette.record)
        } else if let minutes = entry.minutesUntil {
            Pill(text: "in \(DeckFormat.length(minutes: minutes))", foreground: palette.tagText, background: palette.tagBackground)
        }
    }

    private var rsvpText: String {
        if entry.isTentative { return " · Maybe" }
        return entry.isDeclined ? " · Declined" : ""
    }

    private var detailText: String {
        let event = entry.event
        var parts: [String] = []
        if !event.isAllDay { parts.append(DeckFormat.length(from: event.start, to: event.end)) }
        if !entry.people.isEmpty { parts.append(entry.people.joined(separator: ", ")) }
        if let location = event.location, !location.isEmpty { parts.append(location) }
        return parts.joined(separator: " · ")
    }
}
