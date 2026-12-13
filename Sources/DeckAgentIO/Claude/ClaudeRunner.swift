import DeckCore
import Foundation
import Synchronization

public final class ClaudeRunner: AgentRunner {
    private static let tick: Duration = .milliseconds(250)
    private static let grace: Duration = .seconds(1)

    private let executable: @Sendable () -> URL?
    private let idleTimeout: Duration
    private let lastActivity = Mutex<[AgentRunID: ContinuousClock.Instant]>([:])

    public init(executable: @escaping @Sendable () -> URL?, idleTimeout: Duration = .seconds(20)) {
        self.executable = executable
        self.idleTimeout = idleTimeout
    }

    public func noteActivity(for run: AgentRunID) {
        lastActivity.withLock { runs in
            if runs[run] != nil { runs[run] = .now }
        }
    }

    public func run(_ request: AgentRequest) async throws(AgentRunError) -> AgentReply {
        guard let url = executable() else { throw .claudeNotFound }
        guard !Task.isCancelled else { throw .cancelled }
        let workspace = try RunWorkspace(access: request.access)
        defer { workspace.remove() }
        lastActivity.withLock { $0[request.run] = .now }
        defer { lastActivity.withLock { $0[request.run] = nil } }

        let (events, sink) = AsyncStream<RunEvent>.makeStream()
        let child = ChildProcess()
        let output = Pipe()
        let errors = Pipe()
        let process = Process()
        process.executableURL = url
        process.arguments = Self.arguments(for: request, config: workspace.configFile)
        process.currentDirectoryURL = workspace.directory
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = output
        process.standardError = errors
        process.terminationHandler = { finished in
            child.markExited()
            sink.yield(.exited(finished.terminationStatus))
        }
        Self.forward(output.fileHandleForReading, to: sink, as: RunEvent.output, closed: .outputClosed)
        Self.forward(errors.fileHandleForReading, to: sink, as: RunEvent.diagnostics, closed: nil)
        let ticker = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.tick)
                sink.yield(.tick)
            }
        }
        defer {
            ticker.cancel()
            output.fileHandleForReading.readabilityHandler = nil
            errors.fileHandleForReading.readabilityHandler = nil
            sink.finish()
        }

        do {
            try process.run()
        } catch {
            AgentIOLog.logger.error("Could not start claude: \(error.localizedDescription, privacy: .public)")
            throw .claudeNotFound
        }
        child.launched(pid: process.processIdentifier)
        defer { withExtendedLifetime(process) {} }
        return try await withTaskCancellationHandler { () async throws(AgentRunError) -> AgentReply in
            try await monitor(events, run: request.run, child: child)
        } onCancel: {
            child.terminate(grace: Self.grace)
        }
    }

    private func monitor(
        _ events: AsyncStream<RunEvent>,
        run: AgentRunID,
        child: ChildProcess
    ) async throws(AgentRunError) -> AgentReply {
        var state = RunMonitor()
        defer {
            if let text = String(bytes: state.diagnostics, encoding: .utf8), !text.isEmpty {
                AgentIOLog.logger.debug("claude stderr: \(text, privacy: .private)")
            }
        }
        do throws(AgentRunError) {
            for await event in events {
                try state.handle(event) { noteActivity(for: run) }
                if state.isFinished { break }
                if case .tick = event, idleTime(of: run) > idleTimeout { throw .timedOut }
            }
        } catch {
            child.terminate(grace: Self.grace)
            throw error
        }
        guard !Task.isCancelled else {
            child.terminate(grace: Self.grace)
            throw .cancelled
        }
        if let reply = state.reply { return reply }
        if let code = state.exitCode, code != 0 { throw .failed(code: code) }
        throw .invalidOutput
    }

    private func idleTime(of run: AgentRunID) -> Duration {
        let last = lastActivity.withLock { $0[run] } ?? .now
        return last.duration(to: .now)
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

    static func arguments(for request: AgentRequest, config: URL) -> [String] {
        [
            "-p",
            "--output-format", "stream-json",
            "--verbose",
            "--model", request.model,
            "--effort", request.effort,
            "--tools", "",
            "--no-session-persistence",
            "--disable-slash-commands",
            "--setting-sources", "",
            "--strict-mcp-config",
            "--mcp-config", config.path,
            "--allowedTools", "mcp__deck__*",
            "--system-prompt", request.systemPrompt,
            request.prompt,
        ]
    }
}
