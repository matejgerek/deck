import Foundation

struct QuietProbeReport: Encodable {
    var totalMinutes: Double
    var armedMinute: Double?
    var countdownMinutes: [Double] = []
    var stopMinute: Double?
    var longestQuietSeconds: Double = 0
    var segmentsRead: Int
    var segmentsMissing: [String]
}
