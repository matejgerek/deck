import DeckCore
import Foundation

extension AgentStore {
    func beginListening() {
        listenCount += 1
        let id = listenCount
        let runID = AgentRunID("r_" + String(UInt64.random(in: .min ... .max), radix: 36))
        let dictation = services.dictation
        let locale = context.locale()
        let services = services
        let systemPrompt = context.systemPrompt
        let warmup = Task<AgentAccess?, Never> {
            guard let access = try? await services.endpoint.open(for: runID) else { return nil }
            guard !Task.isCancelled else {
                await services.endpoint.revoke(runID)
                return nil
            }
            await services.runner.warm(AgentRequest(run: runID, prompt: "", systemPrompt: systemPrompt, access: access))
            return access
        }
        let opened = queued { () async -> Result<AsyncStream<String>, DictationError> in
            do throws(DictationError) {
                return .success(try await dictation.start(locale: locale))
            } catch {
                return .failure(error)
            }
        }
        var session = AgentListening(id: id, runID: runID, started: activity.now(), opened: opened, warmup: warmup)
        session.partials = Task { [weak self] in
            switch await opened.value {
            case let .failure(error):
                self?.dictationFailed(error, in: id)
            case let .success(stream):
                for await partial in stream {
                    guard let self, self.listening?.id == id else { return }
                    self.phase = .listening(partial)
                }
            }
        }
        session.limit = Task { [weak self] in
            guard let limit = self?.timing.maxListen else { return }
            try? await Task.sleep(for: limit)
            guard !Task.isCancelled else { return }
            self?.talkReleased()
        }
        listening = session
        show(.listening(""))
    }

    func endListening(_ id: Int) async {
        guard let session = listening, session.id == id else { return }
        guard case .success = await session.opened.value else { return }
        guard listening?.id == id else { return }
        let dictation = services.dictation
        let finished = await queued { () async -> Result<String, DictationError> in
            do throws(DictationError) {
                return .success(try await dictation.finish())
            } catch {
                return .failure(error)
            }
        }.value
        let text: String
        switch finished {
        case let .success(heard): text = heard
        case let .failure(error):
            dictationFailed(error, in: id)
            return
        }
        guard listening?.id == id else { return }
        session.stop()
        listening = nil
        let request = AgentText.oneLine(text)
        guard !request.isEmpty else {
            discardWarmup(session)
            show(.idle)
            return
        }
        startRun(request, listened: activity.milliseconds(since: session.started), runID: session.runID, warmup: session.warmup)
    }

    func cancelListening() {
        guard let session = listening else { return }
        session.stop()
        listening = nil
        discardWarmup(session)
        show(.idle)
        let dictation = services.dictation
        let opened = session.opened
        opened.cancel()
        // Reaches a start still in flight; the queue holds the next start until it is done.
        let interrupted = Task { await dictation.cancel() }
        queued {
            await interrupted.value
            if case .success = await opened.value {
                await dictation.cancel()
            }
        }
    }

    private func dictationFailed(_ error: DictationError, in id: Int) {
        guard let session = listening, session.id == id else { return }
        session.stop()
        listening = nil
        discardWarmup(session)
        StateLog.state.error("Dictation failed: \(String(describing: error), privacy: .public)")
        show(.failed(AgentText.message(for: error), undoable: false))
        let dictation = services.dictation
        queued { await dictation.cancel() }
    }

    private func discardWarmup(_ session: AgentListening) {
        let services = services
        let runID = session.runID
        let warmup = session.warmup
        warmup.cancel()
        Task {
            _ = await warmup.value
            await services.runner.discard(runID)
            await services.endpoint.revoke(runID)
        }
    }

    // Start, finish and cancel reach the dictation one at a time, so a late cancel can't end the next session.
    @discardableResult
    private func queued<Value: Sendable>(_ operation: @escaping @Sendable () async -> Value) -> Task<Value, Never> {
        let previous = dictationQueue
        let next = Task {
            await previous?.value
            return await operation()
        }
        dictationQueue = Task { _ = await next.value }
        return next
    }
}
