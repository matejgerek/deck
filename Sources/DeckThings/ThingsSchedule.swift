import DeckCore
import Foundation

enum ThingsSchedule {
    static func decode(start: Int, startDate: Int?, isEvening: Bool, today: Int) -> TodoSchedule? {
        guard start != 0 else { return nil }
        if let startDate {
            if startDate <= today { return isEvening ? .evening : .today }
            return ThingsPackedDate.decode(startDate).map(TodoSchedule.date)
        }
        return start == 2 ? .someday : nil
    }
}
