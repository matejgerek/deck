import DeckCore
import DeckState
import SwiftUI

struct NowDetails<Hints: View>: View {
    @Environment(\.colorScheme) private var scheme
    let status: NowStatus
    let openCount: Int?
    let joinHint: JoinHint?
    @ViewBuilder let hints: (JoinHint) -> Hints

    var body: some View {
        let palette = Palette.current(scheme)
        VStack(alignment: .leading, spacing: Spacing.xs) {
            switch status {
            case let .inMeeting(entry, left, _):
                title(entry.event.title)
                detail(([DeckFormat.length(minutes: left) + " left"] + [entry.people.joined(separator: ", ")]).filter { !$0.isEmpty })
                if let joinHint { hints(joinHint) }
            case let .free(next, _):
                if let joinHint {
                    detail(["Next", BoardFormat.range(next.event)])
                    title(next.event.title)
                    hints(joinHint)
                } else {
                    Text("Next").font(TypeScale.nowDetail).foregroundStyle(palette.text2)
                    title(next.event.title)
                    detail([BoardFormat.range(next.event), place(next.event)].compactMap(\.self))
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

    private func place(_ event: CalendarEvent) -> String? {
        if let link = event.callLink { return BoardFormat.service(link.service) }
        return event.location
    }
}
