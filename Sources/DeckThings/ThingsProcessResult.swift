import Foundation

struct ThingsProcessResult: Sendable {
    var status: Int32
    var output: String
    var errorOutput: String
    var timedOut: Bool
}
