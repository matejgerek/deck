import DeckCore
import Foundation

enum TodayCursor: Hashable {
    case todo(TodoID)
    case olderRow
    case doneRow
}
