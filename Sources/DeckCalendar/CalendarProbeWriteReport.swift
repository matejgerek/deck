import Foundation

struct CalendarProbeWriteReport: Encodable {
    var calendar: String?
    var steps: [CalendarProbeStep] = []
    var cleanedUp = false
}
