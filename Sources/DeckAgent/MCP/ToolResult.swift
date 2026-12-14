import DeckCore
import Foundation

struct ToolResult: Sendable {
    var text: String
    var isError: Bool
    var items: Int
    var outcome: ActivityOutcome
    var isComplete = true

    static func ok(_ text: String, items: Int = 1) -> ToolResult {
        ToolResult(text: text, isError: false, items: items, outcome: .ok)
    }

    static func ok(lines: [String], items: Int = 1) -> ToolResult {
        ok(lines.joined(separator: "\n"), items: items)
    }

    static func failure(_ text: String, items: Int = 0) -> ToolResult {
        ToolResult(text: text, isError: true, items: items, outcome: .failed)
    }

    static func invalid(_ problems: [String], tool: String) -> ToolResult {
        let lines = problems.map { "- " + $0 }
        return failure((["Nothing was changed. Fix these and call \(tool) again:"] + lines).joined(separator: "\n"))
    }

    static func changes(_ report: ChangeReport) -> ToolResult {
        var result = ok(lines: report.lines, items: report.attempted)
        result.isComplete = !report.stopped && report.done == report.attempted
        if report.stopped {
            result.outcome = .cancelled
        } else if report.done == 0 {
            result.isError = true
            result.outcome = .failed
        }
        return result
    }
}
