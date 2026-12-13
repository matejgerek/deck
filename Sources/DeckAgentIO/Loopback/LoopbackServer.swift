import DeckCore
import Foundation
import Network
import Synchronization

public actor LoopbackServer: AgentEndpoint {
    public typealias Handler = @Sendable (AgentRunID, Data) async -> Data?

    private static let startLimit: Duration = .seconds(3)

    private nonisolated let handler = Mutex<Handler?>(nil)
    private let queue = DispatchQueue(label: "com.matejgerek.deck.loopback")
    private var listener: NWListener?
    private var port: UInt16?
    private var startup: Task<UInt16?, Never>?
    private var tokens: [AgentRunID: String] = [:]
    private var connections: [ObjectIdentifier: NWConnection] = [:]

    public init() {}

    public nonisolated func setHandler(_ handler: @escaping Handler) {
        self.handler.withLock { $0 = handler }
    }

    nonisolated func currentHandler() -> Handler? {
        handler.withLock { $0 }
    }

    public func open(for run: AgentRunID) async throws(AgentRunError) -> AgentAccess {
        guard let port = await startIfNeeded(), let url = URL(string: "http://127.0.0.1:\(port)/mcp") else {
            throw .endpointUnavailable
        }
        let token = RunToken.make()
        tokens[run] = token
        return AgentAccess(url: url, token: token)
    }

    public func revoke(_ run: AgentRunID) {
        tokens[run] = nil
        if tokens.isEmpty { stop() }
    }

    func authorize(_ header: String?) -> LoopbackGrant? {
        guard let header, header.count > 7, header.prefix(7).lowercased() == "bearer " else { return nil }
        let presented = String(header.dropFirst(7))
        var grant: LoopbackGrant?
        for (run, token) in tokens where RunToken.matches(presented, token) {
            grant = LoopbackGrant(run: run, token: token)
        }
        return grant
    }

    func isLive(_ grant: LoopbackGrant) -> Bool {
        tokens[grant.run] == grant.token
    }

    private func startIfNeeded() async -> UInt16? {
        if let port { return port }
        if let startup { return await startup.value }
        let task = Task { await start() }
        startup = task
        let port = await task.value
        startup = nil
        return port
    }

    private func start() async -> UInt16? {
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: .any)
        parameters.acceptLocalOnly = true
        let listener: NWListener
        do {
            listener = try NWListener(using: parameters)
        } catch {
            AgentIOLog.logger.error("Loopback listener failed: \(error.localizedDescription, privacy: .public)")
            return nil
        }
        let (states, sink) = AsyncStream<NWListener.State>.makeStream()
        listener.stateUpdateHandler = { [weak self] state in
            sink.yield(state)
            if case .failed = state { Task { await self?.listenerFailed(listener) } }
        }
        listener.newConnectionHandler = { [weak self] connection in
            Task { await self?.accept(connection) }
        }
        listener.start(queue: queue)
        let ready = try? await Deadline.run(Self.startLimit, onTimeout: { listener.cancel() }, operation: {
            for await state in states {
                switch state {
                case .ready: return true
                case .failed, .cancelled: return false
                default: continue
                }
            }
            return false
        })
        guard ready == true, let port = listener.port?.rawValue else {
            listener.cancel()
            AgentIOLog.logger.error("Loopback listener did not become ready")
            return nil
        }
        self.listener = listener
        self.port = port
        AgentIOLog.logger.info("Loopback listener ready on port \(port, privacy: .public)")
        return port
    }

    private func accept(_ connection: NWConnection) {
        guard listener != nil, let port else { return connection.cancel() }
        let id = ObjectIdentifier(connection)
        connections[id] = connection
        connection.start(queue: queue)
        let served = LoopbackConnection(connection: connection, port: port, server: self)
        Task {
            await served.serve()
            self.forget(id)
        }
    }

    private func forget(_ id: ObjectIdentifier) {
        connections[id] = nil
    }

    private func listenerFailed(_ failed: NWListener) {
        guard failed === listener else { return }
        AgentIOLog.logger.error("Loopback listener failed; it restarts on the next run")
        stop()
    }

    private func stop() {
        listener?.cancel()
        listener = nil
        port = nil
        for connection in connections.values { connection.cancel() }
        connections = [:]
    }
}
