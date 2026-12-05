import DeckCore
import Foundation

enum ThingsReminderTime {
    static func decode(_ value: Int) -> TimeOfDay? {
        let time = TimeOfDay(hour: (value >> 26) & 0x1F, minute: (value >> 20) & 0x3F)
        guard (0..<24).contains(time.hour), (0..<60).contains(time.minute) else { return nil }
        return time
    }
}
