import DeckCore
import Foundation

extension AgentStore {
    public func toolBegan(run id: AgentRunID, action: String, target: ActivityTarget?) {
        guard isLive(id) else { return }
        let step = AgentStep(action: action, target: target)
        if let last = steps.indices.last, steps[last].isOpen {
            steps[last] = step
            if last == 0 { present(step, restart: false) }
            return
        }
        run?.toolCalls += 1
        steps.append(step)
        if steps.count == 1 {
            present(step, restart: true)
        } else {
            advance()
        }
    }

    public func toolEnded(run id: AgentRunID) {
        guard isLive(id) else { return }
        if let last = steps.indices.last { steps[last].isOpen = false }
        changes = actions.changes(in: id).count
        advance()
    }

    public func label(on target: ActivityTarget) -> String? {
        guard let cursor, cursor.target == target else { return nil }
        return cursor.label
    }

    func waitForSteps() async {
        guard !steps.isEmpty else { return }
        for index in steps.indices { steps[index].isOpen = false }
        advance()
        guard !steps.isEmpty else { return }
        await withCheckedContinuation { drained.append($0) }
    }

    func clearSteps() {
        stepTimer?.cancel()
        steps = []
        stepShown = nil
        cursor = nil
        resumeDrained()
    }

    private func advance() {
        stepTimer?.cancel()
        while let front = steps.first, !front.isOpen {
            let remaining = stepShown.map { timing.dwell - ($0.duration(to: .now)) } ?? .zero
            if remaining > .zero {
                stepTimer = Task { [weak self] in
                    try? await Task.sleep(for: remaining)
                    guard !Task.isCancelled else { return }
                    self?.advance()
                }
                return
            }
            steps.removeFirst()
            if let next = steps.first {
                present(next, restart: true)
            } else {
                stepShown = nil
                cursor = nil
            }
        }
        if steps.isEmpty { resumeDrained() }
    }

    private func present(_ step: AgentStep, restart: Bool) {
        if restart { stepShown = .now }
        let next = step.target.map { AgentCursor(target: $0, label: label(for: step, target: $0)) }
        if cursor != next { cursor = next }
        if let target = next?.target { follow(target) }
        if let request = run?.request, phase != .working(request, action: step.action) {
            phase = .working(request, action: step.action)
        }
    }

    private func label(for step: AgentStep, target: ActivityTarget) -> String {
        guard let title = activity.title(for: target), !title.isEmpty, step.action.contains(title) else { return step.action }
        let rest = AgentText.oneLine(step.action.replacingOccurrences(of: title, with: " "))
        return rest.isEmpty ? step.action : rest
    }

    private func follow(_ target: ActivityTarget) {
        let confirm = context.confirm
        Task { [weak self] in
            let confirmed = await confirm(target)
            guard let self, confirmed != target, self.cursor?.target == target else { return }
            self.cursor?.target = confirmed
        }
    }

    private func resumeDrained() {
        let waiting = drained
        drained = []
        for continuation in waiting { continuation.resume() }
    }
}
