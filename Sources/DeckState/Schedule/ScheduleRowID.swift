import DeckCore
import Foundation

public enum ScheduleRowID: Hashable, Sendable {
    case event(EventID)
    case gap(Date)
}
