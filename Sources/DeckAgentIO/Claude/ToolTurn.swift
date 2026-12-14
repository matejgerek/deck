import Foundation

struct ToolTurn {
    private var calls: Set<String> = []
    private var failed = false
    private var answered: Set<String> = []
    private var doneLine: String?
    private var ended = false

    mutating func note(_ line: StreamLine) {
        for use in line.toolUses {
            if let id = use.id { calls.insert(id) }
            if let done = use.input?.done?.trimmingCharacters(in: .whitespacesAndNewlines), !done.isEmpty { doneLine = done }
        }
        for result in line.toolResults {
            if let id = result.toolUseID { answered.insert(id) }
            if result.isError == true { failed = true }
        }
        if line.endsWithToolUse { ended = true }
    }

    var finalLine: String? {
        guard ended, !failed, !calls.isEmpty, calls.isSubset(of: answered) else { return nil }
        return doneLine
    }
}
