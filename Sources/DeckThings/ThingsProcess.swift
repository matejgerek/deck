import Foundation
import Synchronization

enum ThingsProcess {
    static func run(_ executable: String, _ arguments: [String], timeout: TimeInterval) async throws -> ThingsProcessResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        let box = ThingsProcessBox(process)
        let result = try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                DispatchQueue.global(qos: .userInitiated).async {
                    continuation.resume(with: Result { try runBlocking(process, in: box, timeout: timeout) })
                }
            }
        } onCancel: {
            box.terminate()
        }
        if result.status != 0 { try Task.checkCancellation() }
        return result
    }

    private static func runBlocking(_ process: Process, in box: ThingsProcessBox, timeout: TimeInterval) throws -> ThingsProcessResult {
        let output = Pipe(), errors = Pipe()
        process.standardOutput = output
        process.standardError = errors
        process.standardInput = FileHandle.nullDevice
        try box.launch()
        let timedOut = Atomic<Bool>(false)
        let watchdog = DispatchWorkItem {
            guard box.isRunning else { return }
            timedOut.store(true, ordering: .releasing)
            box.terminate()
        }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: watchdog)
        let group = DispatchGroup()
        let errorBox = Mutex<Data>(Data())
        group.enter()
        DispatchQueue.global(qos: .userInitiated).async {
            let data = (try? errors.fileHandleForReading.readToEnd()) ?? Data()
            errorBox.withLock { $0 = data }
            group.leave()
        }
        let outputData = (try? output.fileHandleForReading.readToEnd()) ?? Data()
        group.wait()
        process.waitUntilExit()
        watchdog.cancel()
        let errorData = errorBox.withLock { $0 }
        return ThingsProcessResult(
            status: process.terminationStatus,
            output: (String(bytes: outputData, encoding: .utf8) ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
            errorOutput: String(bytes: errorData, encoding: .utf8) ?? "",
            timedOut: timedOut.load(ordering: .acquiring)
        )
    }
}
