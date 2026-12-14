import DeckCore
import Foundation

extension ActionCenter {
    public func changes(in run: AgentRunID) -> RunChanges {
        guard let entry = runs[run] else { return RunChanges() }
        return RunChanges(count: entry.changes, notUndoable: entry.notUndoable)
    }

    @discardableResult
    public func finish(_ run: AgentRunID, summary: String) -> Bool {
        guard var entry = runs[run] else { return false }
        entry.isFinished = true
        entry.summary = summary
        guard current?.run == run, !entry.steps.isEmpty else {
            runs[run] = nil
            return false
        }
        runs[run] = entry
        return true
    }

    public func finishOutside(_ run: AgentRunID, summary: String) {
        let made = changes(in: run)
        let undoable = finish(run, summary: summary)
        guard made.count >= 1 else { return }
        show(Toast(text: summary, action: undoable ? .undo : nil))
    }

    func record(_ step: UndoStep?, in run: AgentRunID) {
        var entry = runs[run] ?? RunUndo()
        entry.changes += 1
        if let step {
            entry.steps.append(step)
        } else {
            entry.notUndoable += 1
        }
        runs[run] = entry
        if step != nil {
            replaceUndo(with: .run(run))
        }
    }

    func undoRun(_ run: AgentRunID) {
        guard let entry = runs.removeValue(forKey: run) else { return }
        isUndoingRun = true
        for step in entry.steps.reversed() {
            step.handler()
        }
        isUndoingRun = false
        activity.log(
            "action.undone",
            corr: run.rawValue,
            p: ["undid": "agent.run", "changes": .int(entry.steps.count), "not_undoable": .int(entry.notUndoable)]
        )
        let undone = entry.summary.map { "Undone · \($0)" } ?? "Undone"
        let kept = entry.notUndoable == 1 ? "1 change stays" : "\(entry.notUndoable) changes stay"
        show(Toast(text: entry.notUndoable > 0 ? "\(undone) · \(kept)" : undone))
    }
}
