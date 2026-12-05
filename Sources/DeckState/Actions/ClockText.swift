import Foundation

enum ClockText {
    static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour().minute())
    }

    static func range(from start: Date, to end: Date) -> String {
        "\(time(start))–\(time(end))"
    }
}
