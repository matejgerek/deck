import Darwin
import DeckCore
import Foundation
import Synchronization

public final class ClaudeRunner: AgentRunner {
    private static let tick: Duration = .milliseconds(250)
    private static let grace: Duration = .seconds(1)
    private static let quitGrace: Duration = .milliseconds(500)
    private static let maxTurns = 12
    private static let live = Mutex<[AgentRunID: (child: ChildProcess, workspace: RunWorkspace)]>([:])

    private struct WarmPool {
        var processes: [AgentRunID: WarmProcess] = [:]
        var warming: Set<AgentRunID> = []
        var discarded: Set<AgentRunID> = []
    }

    private let executable: @Sendable () -> URL?
    private let idleTimeout: Duration
    private let runLimit: Duration
    private let clocks = Mutex<[AgentRunID: RunClock]>([:])
    private let warmPool = Mutex(WarmPool())

    public init(
        executable: @escaping @Sendable () -> URL?,
        idleTimeout: Duration = .seconds(20),
        runLimit: Duration = .seconds(90)
    ) {
        self.executable = executable
        self.idleTimeout = idleTimeout
        self.runLimit = runLimit
    }

    public static func terminateAll() {
        let running = live.withLock { runs in
            defer { runs = [:] }
            return Array(runs.values)
        }
        for run in running {
            run.child.terminateBlocking(grace: quitGrace)
            run.workspace.remove()
        }
    }

    public func requestBegan(for run: AgentRunID) {
        updateClock(of: run) { $0.requestsInFlight += 1 }
    }

    public func requestEnded(for run: AgentRunID) {
        updateClock(of: run) { $0.requestsInFlight = max(0, $0.requestsInFlight - 1) }
    }

    public func warm(_ request: AgentRequest) async {
        guard !Task.isCancelled else { return }
        let (stale, skip) = warmPool.withLock { pool -> ([WarmProcess], Bool) in
            if pool.discarded.remove(request.run) != nil { return ([], true) }
            pool.warming.insert(request.run)
            let existing = Array(pool.processes.values)
            pool.processes.removeAll()
            return (existing, false)
        }
        for process in stale {
            Self.live.withLock { $0[process.run] = nil }
            process.tearDown(grace: Self.grace)
        }
        guard !skip else { return }
        guard let launched = try? launch(request) else {
            warmPool.withLock {
                $0.warming.remove(request.run)
                $0.discarded.remove(request.run)
            }
            return
        }
        let shouldDiscard = warmPool.withLock { pool -> Bool in
            pool.warming.remove(request.run)
            if pool.discarded.remove(request.run) != nil { return true }
            pool.processes[request.run] = launched
            return false
        }
        if shouldDiscard {
            Self.live.withLock { $0[request.run] = nil }
            launched.tearDown(grace: Self.grace)
        }
    }

    public func discard(_ run: AgentRunID) async {
        let removed = warmPool.withLock { pool -> WarmProcess? in
            if let existing = pool.processes.removeValue(forKey: run) { return existing }
            if pool.warming.contains(run) { pool.discarded.insert(run) }
            return nil
        }
        guard let removed else { return }
        Self.live.withLock { $0[run] = nil }
        removed.tearDown(grace: Self.grace)
    }

    public func run(_ request: AgentRequest) async throws(AgentRunError) -> AgentReply {
        guard !Task.isCancelled else { throw .cancelled }
        let launched: WarmProcess = if let warm = takeWarm(for: request.run) { warm } else { try launch(request) }
        defer {
            Self.live.withLock { $0[request.run] = nil }
            launched.workspace.remove()
            withExtendedLifetime(launched.process) {}
        }
        clocks.withLock { $0[request.run] = RunClock() }
        defer { clocks.withLock { $0[request.run] = nil } }

        let sink = launched.sink
        let ticker = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.tick)
                sink.yield(.tick)
            }
        }
        defer {
            ticker.cancel()
            launched.finishStreams()
        }

        let outcome: Result<AgentReply, AgentRunError> = await withTaskCancellationHandler {
            Self.send(request.prompt, to: launched.input.fileHandleForWriting, sink: sink)
            do throws(AgentRunError) {
                return .success(try await monitor(launched.events, run: request.run, child: launched.child))
            } catch {
                return .failure(error)
            }
        } onCancel: {
            launched.child.terminate(grace: Self.grace)
        }
        return try outcome.get()
    }

    private func takeWarm(for run: AgentRunID) -> WarmProcess? {
        let warm = warmPool.withLock { pool -> WarmProcess? in
            pool.discarded.remove(run)
            return pool.processes.removeValue(forKey: run)
        }
        guard let warm else { return nil }
        guard !warm.child.hasExited else {
            Self.live.withLock { $0[run] = nil }
            warm.tearDown(grace: Self.grace)
            return nil
        }
        return warm
    }

    private func launch(_ request: AgentRequest) throws(AgentRunError) -> WarmProcess {
        guard let url = executable() else { throw .claudeNotFound }
        let workspace = try RunWorkspace(access: request.access, systemPrompt: request.systemPrompt)
        let (events, sink) = AsyncStream<RunEvent>.makeStream()
        let child = ChildProcess()
        let input = Pipe(), output = Pipe(), errors = Pipe()
        let process = Process()
        process.executableURL = url
        process.arguments = Self.arguments(for: request, workspace: workspace)
        process.currentDirectoryURL = workspace.directory
        process.standardInput = input
        process.standardOutput = output
        process.standardError = errors
        process.terminationHandler = { finished in
            child.markExited()
            sink.yield(.exited(finished.terminationStatus))
        }
        Self.forward(output.fileHandleForReading, to: sink, as: RunEvent.output, closed: .outputClosed)
        Self.forward(errors.fileHandleForReading, to: sink, as: RunEvent.diagnostics, closed: nil)
        do {
            try process.run()
        } catch {
            output.fileHandleForReading.readabilityHandler = nil
            errors.fileHandleForReading.readabilityHandler = nil
            sink.finish()
            workspace.remove()
            AgentIOLog.logger.error("Could not start claude: \(error.localizedDescription, privacy: .public)")
            throw .claudeNotFound
        }
        child.launched(pid: process.processIdentifier)
        Self.live.withLock { $0[request.run] = (child, workspace) }
        return WarmProcess(
            run: request.run, workspace: workspace, child: child, process: process,
            input: input, output: output, errors: errors, events: events, sink: sink
        )
    }

    private func monitor(
        _ events: AsyncStream<RunEvent>,
        run: AgentRunID,
        child: ChildProcess
    ) async throws(AgentRunError) -> AgentReply {
        var state = RunMonitor()
        let started = ContinuousClock.now
        defer {
            if let text = String(bytes: state.diagnostics, encoding: .utf8), !text.isEmpty {
                AgentIOLog.logger.debug("claude stderr: \(text, privacy: .private)")
            }
        }
        do throws(AgentRunError) {
            for await event in events {
                try state.handle(event) { noteActivity(for: run) }
                if state.isFinished { break }
                guard case .tick = event else { continue }
                if idleTime(of: run) > idleTimeout || started.duration(to: .now) > runLimit { throw .timedOut }
            }
        } catch {
            child.terminate(grace: Self.grace)
            throw error
        }
        child.terminate(grace: Self.grace)
        guard !Task.isCancelled else { throw .cancelled }
        if let reply = state.reply { return reply }
        if let code = state.exitCode, code != 0 { throw .failed(code: code) }
        throw .invalidOutput
    }

    private func noteActivity(for run: AgentRunID) {
        updateClock(of: run) { _ in }
    }

    private func updateClock(of run: AgentRunID, _ change: (inout RunClock) -> Void) {
        clocks.withLock { runs in
            guard var clock = runs[run] else { return }
            change(&clock)
            clock.lastActivity = .now
            runs[run] = clock
        }
    }

    private func idleTime(of run: AgentRunID) -> Duration {
        clocks.withLock { $0[run]?.idle } ?? .zero
    }

    private static func send(_ prompt: String, to handle: FileHandle, sink: AsyncStream<RunEvent>.Continuation) {
        DispatchQueue.global(qos: .userInitiated).async {
            _ = fcntl(handle.fileDescriptor, F_SETNOSIGPIPE, 1)
            do {
                try handle.write(contentsOf: Data(prompt.utf8))
                try handle.close()
            } catch {
                AgentIOLog.logger.error("Could not send the prompt to claude: \(error.localizedDescription, privacy: .public)")
                try? handle.close()
                sink.yield(.promptFailed)
            }
        }
    }

    private static func forward(
        _ handle: FileHandle,
        to sink: AsyncStream<RunEvent>.Continuation,
        as event: @escaping @Sendable (Data) -> RunEvent,
        closed: RunEvent?
    ) {
        handle.readabilityHandler = { readable in
            let data = readable.availableData
            if data.isEmpty {
                readable.readabilityHandler = nil
                if let closed { sink.yield(closed) }
            } else {
                sink.yield(event(data))
            }
        }
    }

    static func arguments(for request: AgentRequest, workspace: RunWorkspace) -> [String] {
        [
            "-p",
            "--output-format", "stream-json",
            "--verbose",
            "--model", request.model,
            "--effort", request.effort,
            "--max-turns", String(maxTurns),
            "--tools", "",
            "--no-session-persistence",
            "--disable-slash-commands",
            "--setting-sources", "",
            "--strict-mcp-config",
            "--mcp-config", workspace.configFile.path,
            "--allowedTools", "mcp__deck__*",
            "--system-prompt-file", workspace.systemPromptFile.path,
        ]
    }
}
