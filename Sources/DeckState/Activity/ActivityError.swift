import DeckCore
import Foundation

enum ActivityError {
    static func code(_ error: any Error) -> String {
        if error is TimeoutError { return "timeout" }
        if error is CancellationError { return "cancelled" }
        return code(String(describing: error))
    }

    static func code(_ text: String) -> String {
        let head = text.prefix { $0.isLetter || $0.isNumber || $0 == "_" }
        return head.isEmpty ? "failed" : String(head)
    }

    static func outcome(_ error: any Error) -> ActivityOutcome {
        error is TimeoutError ? .timeout : .failed
    }
}
