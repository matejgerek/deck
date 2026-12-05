import DeckCore
import DeckState
import SwiftUI

struct NowDetails: View {
    @Environment(\.colorScheme) private var scheme
    let status: NowStatus
    let openCount: Int?
    let joinKey: String?
    let join: (CalendarEvent) -> Void

    var body: some View {
        let palette = Palette.current(scheme)
        VStack(alignment: .leading, spacing: Spacing.xs) {
            switch status {
            case let .inMeeting(entry, left, _):
                title(entry.event.title)
                detail(([BoardFormat.minutes(left) + " left"] + [entry.people.joined(separator: ", ")]).filter { !$0.isEmpty })
                joinButton(entry.event)
            case let .free(next, _):
                Text("Next").font(TypeScale.nowDetail).foregroundStyle(palette.text2)
                title(next.event.title)
                detail([BoardFormat.range(next.event), place(next.event)].compactMap(\.self))
                if next.event.isMeeting {
                    joinButton(next.event)
                }
            case .clear:
                title("Nothing else on the calendar")
                if let openCount {
                    detail([openCount == 1 ? "1 to-do still open" : "\(openCount) to-dos still open"])
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func title(_ text: String) -> some View {
        Text(text)
            .font(TypeScale.nowTitle)
            .foregroundStyle(Palette.current(scheme).text)
            .lineLimit(2)
    }

    private func detail(_ parts: [String]) -> some View {
        Text(parts.joined(separator: " · "))
            .font(TypeScale.nowDetail)
            .foregroundStyle(Palette.current(scheme).text2)
            .lineLimit(2)
    }

    @ViewBuilder
    private func joinButton(_ event: CalendarEvent) -> some View {
        if event.callLink != nil {
            KeyButton(title: "Join", key: joinKey) { join(event) }
                .padding(.top, Spacing.s)
        }
    }

    private func place(_ event: CalendarEvent) -> String? {
        if let link = event.callLink { return BoardFormat.service(link.service) }
        return event.location
    }
}
