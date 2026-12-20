import Foundation
import Synchronization

final class SocketClient: Sendable {
    private static let lineLimit = 4 * 1024 * 1024
    private static let newline = Data("\n".utf8)
    private static let inFlightLimit = 16
    private static let drainWait: DispatchTimeInterval = .seconds(30)

    let id: Int
    private let descriptor: Int32
    private let isClosed = Mutex(false)
    private let slots = DispatchSemaphore(value: inFlightLimit)
    private let inFlight = DispatchGroup()
    private let writes = DispatchQueue(label: "com.matejgerek.deck.socket.writes")

    init(id: Int, descriptor: Int32) {
        self.id = id
        self.descriptor = descriptor
        var timeout = timeval(tv_sec: 5, tv_usec: 0)
        setsockopt(descriptor, SOL_SOCKET, SO_SNDTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size))
    }

    func start(handle: @escaping AgentSocketServer.Handler, ended: @escaping @Sendable () async -> Void) {
        Thread.detachNewThread {
            var reader = LineReader(descriptor: self.descriptor, limit: Self.lineLimit)
            while let line = reader.next() {
                guard line.contains(where: { $0 > UInt8(ascii: " ") }) else { continue }
                self.slots.wait()
                self.inFlight.enter()
                Task {
                    let reply = await handle(self.id, line)
                    self.writes.async {
                        if let reply { self.send(reply) }
                        self.slots.signal()
                        self.inFlight.leave()
                    }
                }
            }
            self.close()
            Task { await ended() }
        }
    }

    func shutdown() {
        isClosed.withLock { closed in
            if !closed { Darwin.shutdown(descriptor, SHUT_RDWR) }
        }
    }

    private func send(_ reply: Data) {
        guard !isClosed.withLock({ $0 }) else { return }
        if !UnixSocket.write(descriptor, reply + Self.newline) { shutdown() }
    }

    private func close() {
        if inFlight.wait(timeout: .now() + Self.drainWait) == .timedOut { shutdown() }
        writes.sync {
            isClosed.withLock { closed in
                closed = true
                Darwin.close(descriptor)
            }
        }
    }
}
