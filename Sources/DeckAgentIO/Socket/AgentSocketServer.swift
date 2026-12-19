import Foundation
import Synchronization

public actor AgentSocketServer {
    public typealias Handler = @Sendable (_ connection: Int, _ line: Data) async -> Data?
    public typealias Closed = @Sendable (_ connection: Int) async -> Void

    private nonisolated let wanted = Mutex(false)
    private nonisolated let handlers = Mutex<SocketHandlers?>(nil)
    private let url: URL
    private let queue = DispatchQueue(label: "com.matejgerek.deck.socket")
    private var listener: SocketListener?
    private var clients: [Int: SocketClient] = [:]
    private var nextID = 0

    public init(url: URL) {
        self.url = url
    }

    public nonisolated func setHandler(_ handle: @escaping Handler, closed: @escaping Closed) {
        handlers.withLock { $0 = SocketHandlers(handle: handle, closed: closed) }
    }

    public nonisolated func setEnabled(_ enabled: Bool) {
        wanted.withLock { $0 = enabled }
        Task { await self.reconcile() }
    }

    public nonisolated func stopBlocking(timeout: TimeInterval) -> Bool {
        wanted.withLock { $0 = false }
        let semaphore = DispatchSemaphore(value: 0)
        Task {
            await self.reconcile()
            semaphore.signal()
        }
        return semaphore.wait(timeout: .now() + timeout) == .success
    }

    private func reconcile() {
        let want = wanted.withLock { $0 }
        if want, listener == nil {
            start()
        } else if !want, listener != nil {
            stop()
        } else if !want {
            unlink(url.path(percentEncoded: false))
        }
    }

    private func start() {
        let path = url.path(percentEncoded: false)
        let folder = url.deletingLastPathComponent()
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path(percentEncoded: false))
        } catch {
            AgentIOLog.logger.error("Couldn't prepare the agent socket folder: \(error.localizedDescription, privacy: .public)")
            return
        }
        unlink(path)
        listener = SocketListener.open(path: path, queue: queue) { [weak self] client in
            Task { await self?.accept(client) }
        }
        if listener != nil { AgentIOLog.logger.notice("Agent socket ready") }
    }

    private func accept(_ descriptor: Int32) {
        guard listener != nil, let handlers = handlers.withLock({ $0 }) else {
            Darwin.close(descriptor)
            return
        }
        nextID += 1
        let id = nextID
        let client = SocketClient(id: id, descriptor: descriptor)
        clients[id] = client
        client.start(handle: handlers.handle) { [weak self] in
            await handlers.closed(id)
            await self?.forget(id)
        }
    }

    private func forget(_ id: Int) {
        clients[id] = nil
    }

    private func stop() {
        listener?.cancel()
        listener = nil
        for client in clients.values { client.shutdown() }
        clients = [:]
        AgentIOLog.logger.notice("Agent socket closed")
    }
}
