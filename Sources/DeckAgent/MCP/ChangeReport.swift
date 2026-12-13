import DeckState
import Foundation

struct ChangeReport: Sendable {
    var lines: [String] = []
    var done = 0
    var attempted = 0
    var stopped = false

    mutating func add(_ outcome: IntentOutcome, suffix: String = "") {
        attempted += 1
        switch outcome {
        case let .ok(line):
            done += 1
            lines.append(line + suffix)
        case let .refused(reason):
            lines.append("Not done: " + reason)
        }
    }

    mutating func stop(remaining: Int) {
        stopped = true
        let noun = remaining == 1 ? "1 change was" : "\(remaining) changes were"
        lines.append("Stopped: the user cancelled this command, so \(noun) not made.")
    }
}
