import DeckCore
import Foundation

final class WarmProcess: @unchecked Sendable {
    let run: AgentRunID
    let workspace: RunWorkspace
    let child: ChildProcess
    let process: Process
    let input: Pipe
    let output: Pipe
    let errors: Pipe
    let events: AsyncStream<RunEvent>
    let sink: AsyncStream<RunEvent>.Continuation

    init(
        run: AgentRunID,
        workspace: RunWorkspace,
        child: ChildProcess,
        process: Process,
        input: Pipe,
        output: Pipe,
        errors: Pipe,
        events: AsyncStream<RunEvent>,
        sink: AsyncStream<RunEvent>.Continuation
    ) {
        self.run = run
        self.workspace = workspace
        self.child = child
        self.process = process
        self.input = input
        self.output = output
        self.errors = errors
        self.events = events
        self.sink = sink
    }

    func finishStreams() {
        output.fileHandleForReading.readabilityHandler = nil
        errors.fileHandleForReading.readabilityHandler = nil
        sink.finish()
    }

    func tearDown(grace: Duration) {
        try? input.fileHandleForWriting.close()
        finishStreams()
        child.terminate(grace: grace)
        workspace.remove()
    }
}
