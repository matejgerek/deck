import DeckCore
import Foundation

struct CalendarProbeCalendar: Encodable {
    var id: String
    var writable: Bool
    var color: String

    init(_ info: CalendarInfo) {
        id = info.id.rawValue
        writable = info.isWritable
        color = String(
            format: "#%02X%02X%02X",
            Int((info.color.red * 255).rounded()),
            Int((info.color.green * 255).rounded()),
            Int((info.color.blue * 255).rounded())
        )
    }
}
