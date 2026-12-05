import Foundation

struct ProcessRunner: Sendable {
    func run(_ executable: URL, arguments: [String], input: Data, directory: URL) async throws(MeetingsError) -> ProcessResult {
        signal(SIGPIPE, SIG_IGN)
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.currentDirectoryURL = directory
        let stdin = Pipe()
        let stdout = Pipe()
        let stderr = Pipe()
        process.standardInput = stdin
        process.standardOutput = stdout
        process.standardError = stderr
        let box = ProcessBox(process)
        do {
            return try await withTaskCancellationHandler {
                try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<ProcessResult, any Error>) in
                    let output = PipeCollector(stdout)
                    let errors = PipeCollector(stderr)
                    process.terminationHandler = { finished in
                        let status = finished.terminationStatus
                        DispatchQueue.global().async {
                            continuation.resume(returning: ProcessResult(status: status, output: output.wait(), error: errors.wait()))
                        }
                    }
                    do {
                        try process.run()
                    } catch {
                        try? stdout.fileHandleForWriting.close()
                        try? stderr.fileHandleForWriting.close()
                        continuation.resume(throwing: error)
                        return
                    }
                    let writer = stdin.fileHandleForWriting
                    DispatchQueue.global().async {
                        try? writer.write(contentsOf: input)
                        try? writer.close()
                    }
                }
            } onCancel: {
                box.terminate()
            }
        } catch {
            throw .extractorFailed("could not run \(executable.lastPathComponent): \(error)")
        }
    }
}
