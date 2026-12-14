import Foundation
import Synchronization

final class BridgeLink: Sendable {
    private static let launchWait: Duration = .seconds(10)
    private static let retryEvery: TimeInterval = 0.2
    private static let relaunchAfter: Duration = .seconds(30)
    private static let replayWait: Duration = .seconds(2)
    private static let drainWait: Duration = .seconds(30)
    private static let replayID = "deck-bridge-replay"
    private static let unavailableCode = -32_000
    private static let unavailable = "Deck isn't running, or “Let other apps use Deck” is off in Deck Settings."
    private static let newline = Data("\n".utf8)

    private let path: String
    private let app: URL?
    private let state = Mutex(BridgeState())
    private let output = Mutex(())

    init(path: String, app: URL?) {
        self.path = path
        self.app = app
    }

    func run() -> Int32 {
        var input = LineReader(descriptor: STDIN_FILENO)
        while let line = input.next() {
            forward(line)
        }
        let started = ContinuousClock.now
        while state.withLock({ $0.socket >= 0 && $0.awaited > 0 }), ContinuousClock.now - started < Self.drainWait {
            Thread.sleep(forTimeInterval: Self.retryEvery / 4)
        }
        let socket = state.withLock { $0.socket }
        if socket >= 0 { shutdown(socket, SHUT_RDWR) }
        return 0
    }

    private func forward(_ line: Data) {
        guard line.contains(where: { $0 > UInt8(ascii: " ") }) else { return }
        let message = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any]
        let isInitialize = message?["method"] as? String == "initialize"
        if isInitialize { state.withLock { $0.initialize = line } }
        guard let socket = connectedSocket(replaying: !isInitialize) else { return refuse(message) }
        let isRequest = message?["method"] != nil && message?["id"] != nil
        if isRequest { state.withLock { $0.awaited += 1 } }
        guard UnixSocket.write(socket, line + Self.newline) else {
            lose(socket)
            return refuse(message)
        }
    }

    private func connectedSocket(replaying: Bool) -> Int32? {
        let current = state.withLock { $0.socket }
        if current >= 0 { return current }
        guard let socket = connect() else { return nil }
        let replay: Data? = state.withLock { state in
            defer {
                state.socket = socket
                state.hasConnected = true
            }
            guard replaying, state.hasConnected, let initialize = state.initialize else { return nil }
            let replay = Self.replay(of: initialize)
            state.replayPending = replay != nil
            return replay
        }
        Thread.detachNewThread { self.pump(socket) }
        if let replay, UnixSocket.write(socket, replay + Self.newline) { awaitReplay() }
        AgentIOLog.logger.notice("The agent bridge connected to Deck")
        return socket
    }

    private func awaitReplay() {
        let started = ContinuousClock.now
        while state.withLock({ $0.replayPending }), ContinuousClock.now - started < Self.replayWait {
            Thread.sleep(forTimeInterval: Self.retryEvery / 4)
        }
    }

    private func connect() -> Int32? {
        if let socket = UnixSocket.connect(path) { return socket }
        let now = ContinuousClock.now
        let mayLaunch = state.withLock { state in
            guard state.lastLaunch.map({ now - $0 >= Self.relaunchAfter }) ?? true else { return false }
            state.lastLaunch = now
            return true
        }
        guard mayLaunch else { return nil }
        launch()
        while ContinuousClock.now - now < Self.launchWait {
            Thread.sleep(forTimeInterval: Self.retryEvery)
            if let socket = UnixSocket.connect(path) { return socket }
        }
        AgentIOLog.logger.error("The agent bridge couldn't reach Deck")
        return nil
    }

    private func launch() {
        guard let app, app.pathExtension == "app" else { return }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        process.arguments = ["-g", app.path(percentEncoded: false)]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            AgentIOLog.logger.notice("The agent bridge opened Deck")
        } catch {
            AgentIOLog.logger.error("The agent bridge couldn't open Deck: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func pump(_ socket: Int32) {
        var reader = LineReader(descriptor: socket)
        while let line = reader.next() {
            if isReplayAnswer(line) { continue }
            emit(line)
            state.withLock { $0.awaited = max(0, $0.awaited - 1) }
        }
        state.withLock { state in
            if state.socket == socket {
                state.socket = -1
                state.awaited = 0
            }
        }
        Darwin.close(socket)
        AgentIOLog.logger.notice("The agent bridge lost Deck")
    }

    private func lose(_ socket: Int32) {
        state.withLock { state in
            if state.socket == socket {
                state.socket = -1
                state.awaited = 0
            }
        }
        shutdown(socket, SHUT_RDWR)
    }

    private func isReplayAnswer(_ line: Data) -> Bool {
        guard state.withLock({ $0.replayPending }),
              let message = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any],
              message["id"] as? String == Self.replayID else { return false }
        state.withLock { $0.replayPending = false }
        return true
    }

    private func refuse(_ message: [String: Any]?) {
        let id: Any
        let code: Int
        let text: String
        if let message {
            guard message["method"] != nil, let given = message["id"] else { return }
            id = given
            code = Self.unavailableCode
            text = Self.unavailable
        } else {
            id = NSNull()
            code = -32_700
            text = "Parse error"
        }
        let reply: [String: Any] = ["jsonrpc": "2.0", "id": id, "error": ["code": code, "message": text]]
        guard let data = try? JSONSerialization.data(withJSONObject: reply) else { return }
        emit(data)
    }

    private func emit(_ line: Data) {
        output.withLock { _ in
            _ = UnixSocket.write(STDOUT_FILENO, line + Self.newline)
        }
    }

    private static func replay(of initialize: Data) -> Data? {
        guard var message = (try? JSONSerialization.jsonObject(with: initialize)) as? [String: Any] else { return nil }
        message["id"] = replayID
        return try? JSONSerialization.data(withJSONObject: message)
    }
}
