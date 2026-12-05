import DeckCore
import Foundation

enum ThingsPackedDate {
    static func encode(_ day: Day) -> Int {
        day.year << 16 | day.month << 12 | day.day << 7
    }

    static func decode(_ value: Int) -> Day? {
        let day = Day(year: value >> 16, month: (value >> 12) & 0xF, day: (value >> 7) & 0x1F)
        guard (1...12).contains(day.month), (1...31).contains(day.day) else { return nil }
        return day
    }
}
