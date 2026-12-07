import Foundation

struct RateReadings: Hashable, Sendable, CustomStringConvertible {
    var stream: Double?
    var tap: Double?
    var nominal: Double
    var actual: Double

    var best: Double? {
        [stream, nominal > 0 ? nominal : nil, tap].compactMap { $0 }.first { $0 > 0 }
    }

    var description: String {
        func text(_ value: Double?) -> String { value.map { String(format: "%.0f", $0) } ?? "-" }
        return "stream \(text(stream)), tap \(text(tap)), aggregate nominal \(text(nominal)), actual \(text(actual))"
    }
}
