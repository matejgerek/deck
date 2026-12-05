import DeckCore
import Foundation

public enum PaletteItemKind: Hashable, Sendable {
    case add(String)
    case command(CommandID, title: String, shortcut: KeyShortcut?)
    case todo(Todo)
    case meeting(MeetingSearchHit)
}
