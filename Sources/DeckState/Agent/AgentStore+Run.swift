import DeckCore
import Foundation

extension AgentStore {
    func startRun(_ request: String, listened: Int) {
        let id = AgentRunID("r_" + String(UInt64.random(in: .min ... .max), radix: 36))
        let prompt = request + "\n\n" + context.screenText()
        let services = services
        let systemPrompt = context.systemPrompt
        var active = AgentActiveRun(id: id, request: request, started: activity.now())
        activity.log(
            "agent.run_started",
            origin: voice(id),
            p: ["words": .int(request.split(whereSeparator: \.isWhitespace).count), "listen_ms": .int(listened)]
        )
        active.task = Task { [weak self] in
            let result: Result<AgentReply, AgentRunError>
            do throws(AgentRunError) {
                let access = try await services.endpoint.open(for: id)
                let request = AgentRequest(run: id, prompt: prompt, systemPrompt: systemPrompt, access: access)
                result = .success(try await services.runner.run(request))
            } catch {
                result = .failure(error)
            }
            await services.endpoint.revoke(id)
            await self?.finished(id, result)
        }
        run = active
        changes = 0
        show(.thinking(request))
    }

    @discardableResult
    func endRun(_ outcome: ActivityOutcome, reply: AgentReply?) -> (made: RunChanges, undoable: Bool, note: String?) {
        guard let active = run else { return (RunChanges(), false, nil) }
        run = nil
        active.task?.cancel()
        clearSteps()
        let made = actions.changes(in: active.id)
        let summary = reply.map { AgentText.oneLine($0.text) }.flatMap { $0.isEmpty ? nil : $0 }
            ?? AgentText.count(made.count, "change")
        let undoable = actions.finish(active.id, summary: summary)
        finishedRun = undoable ? active.id : nil
        changes = made.count
        var properties: [String: ActivityValue] = [
            "tool_calls": .int(active.toolCalls),
            "changes": .int(made.count),
        ]
        if let cost = reply?.costUSD { properties["cost"] = .double(cost) }
        activity.log(
            "agent.run_finished",
            outcome: outcome,
            ms: activity.milliseconds(since: active.started),
            origin: voice(active.id),
            p: properties
        )
        let note = made.notUndoable > 0 ? "\(AgentText.count(made.notUndoable, "change")) can't be undone" : nil
        return (made, undoable, note)
    }

    private func finished(_ id: AgentRunID, _ result: Result<AgentReply, AgentRunError>) async {
        guard isLive(id) else { return }
        await waitForSteps()
        guard isLive(id) else { return }
        switch result {
        case let .success(reply) where !reply.isError:
            let ended = endRun(.ok, reply: reply)
            let line = AgentText.oneLine(reply.text)
            if ended.made.count < 1 {
                show(.failed(line.isEmpty ? "Nothing changed." : line, undoable: false))
            } else {
                let text = line.isEmpty ? AgentText.count(ended.made.count, "change") + "." : line
                show(.done(AgentSummary(head: "Done.", text: text, undoable: ended.undoable, note: ended.note)))
            }
        case let .success(reply):
            StateLog.state.error("Voice run ended with an error reply")
            let ended = endRun(.failed, reply: reply)
            show(.failed(AgentText.failure(nil, kept: ended.made.count), undoable: ended.undoable))
        case let .failure(error):
            StateLog.state.error("Voice run failed: \(String(describing: error), privacy: .public)")
            let ended = endRun(error == .timedOut ? .timeout : .failed, reply: nil)
            show(.failed(AgentText.failure(error, kept: ended.made.count), undoable: ended.undoable))
        }
    }

    private func voice(_ run: AgentRunID) -> ActivityOrigin {
        ActivityOrigin(actor: .user, source: .voice, command: Self.talkCommand, run: run)
    }
}
