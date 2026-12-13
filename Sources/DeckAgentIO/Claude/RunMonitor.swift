import DeckCore
import Foundation

struct RunMonitor {
    private static let diagnosticsLimit = 64 * 1024
    private static let drainAfterExit: Duration = .seconds(1)
    private static let exitAfterReply: Duration = .seconds(2)

    private var pending = Data()
    private var outputOpen = true
    private var exitedAt: ContinuousClock.Instant?
    private var repliedAt: ContinuousClock.Instant?
    private(set) var exitCode: Int32?
    private(set) var reply: AgentReply?
    private(set) var diagnostics = Data()

    var isFinished: Bool {
        if !outputOpen, exitCode != nil { return true }
        return repliedAt.map { $0.duration(to: .now) > Self.exitAfterReply } ?? false
    }

    mutating func handle(_ event: RunEvent, onLine: () -> Void) throws(AgentRunError) {
        switch event {
        case .output(let data):
            pending.append(data)
            while let newline = pending.firstIndex(of: 0x0A) {
                let line = pending[pending.startIndex..<newline]
                pending.removeSubrange(pending.startIndex...newline)
                onLine()
                try parse(line)
            }
        case .outputClosed:
            outputOpen = false
            if !pending.isEmpty {
                try parse(pending)
                pending.removeAll()
            }
        case .diagnostics(let data):
            if diagnostics.count < Self.diagnosticsLimit { diagnostics.append(data) }
        case .exited(let code):
            exitCode = code
            exitedAt = .now
        case .tick:
            if let exitedAt, exitedAt.duration(to: .now) > Self.drainAfterExit { outputOpen = false }
        }
    }

    private mutating func parse(_ line: Data) throws(AgentRunError) {
        guard let decoded = try? JSONDecoder().decode(StreamLine.self, from: line) else { return }
        if decoded.isInit, !decoded.serverConnected("deck") { throw .serverNotConnected }
        if decoded.isTurnLimit { throw .timedOut }
        if let reply = decoded.reply {
            self.reply = reply
            repliedAt = .now
        }
    }
}
