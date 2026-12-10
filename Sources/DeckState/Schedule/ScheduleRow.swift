import Foundation

public enum ScheduleRow: Identifiable, Hashable, Sendable {
    case event(ScheduleEntry)
    case gap(FreeGap)

    public var id: ScheduleRowID {
        switch self {
        case let .event(entry): .event(entry.id)
        case let .gap(gap): .gap(gap.end)
        }
    }
}
