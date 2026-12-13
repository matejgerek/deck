import Foundation

enum DayWords {
    static func whenProblem(_ text: String?) -> String {
        "when \((text ?? "").quoted()) isn't a day from today on; use today, evening, tomorrow, someday, a weekday name or YYYY-MM-DD"
    }

    static func dayProblem(_ text: String?) -> String {
        "\((text ?? "").quoted()) isn't a date; use YYYY-MM-DD, today, tomorrow or a weekday name"
    }
}
