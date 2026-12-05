import DeckCore
import DeckState
import SwiftUI

struct PaletteRow: View {
    @Environment(\.colorScheme) private var scheme
    var item: PaletteItem
    var isSelected: Bool
    var now: Date

    var body: some View {
        let palette = Palette.current(scheme)
        Row(isSelected: isSelected) {
            VStack(alignment: .leading, spacing: Spacing.suggestionMetaTop) {
                Text(title).font(TypeScale.paletteItem).lineLimit(1)
                if let detail, !detail.isEmpty {
                    Text(detail).font(TypeScale.note).foregroundStyle(palette.text2).lineLimit(1)
                }
            }
            Spacer(minLength: .zero)
            if let key {
                Keycap(key)
            }
        }
    }

    private var title: String {
        switch item.kind {
        case let .add(text): "Add “\(text)” to Today"
        case let .command(_, title, _): title
        case let .todo(todo): todo.title
        case let .meeting(hit): "\(hit.meeting.title) · \(MeetingFormat.when(hit.meeting, now: now))"
        }
    }

    private var detail: String? {
        switch item.kind {
        case .add, .command:
            return nil
        case let .todo(todo):
            let due = todo.deadline.map { "due \(DeckFormat.deadline($0, today: Day(now)))" }
            return [todo.project ?? todo.area, due].compactMap(\.self).joined(separator: " · ")
        case let .meeting(hit):
            return hit.sentence
        }
    }

    private var key: String? {
        switch item.kind {
        case .add: "↵"
        case let .command(_, _, shortcut): shortcut.map(ShortcutLabel.text)
        case .todo, .meeting: nil
        }
    }
}
