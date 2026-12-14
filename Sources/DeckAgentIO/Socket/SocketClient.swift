import Foundation
import Synchronization

final class SocketClient: Sendable {
    private static let lineLimit = 4 * 1024 * 1024
    private static let newline = Data("\n".utf8)

    let id: Int
    private let descriptor: Int32
    private let isClosed = Mutex(false)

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
                Task {
                    guard let reply = await handle(self.id, line) else { return }
                    self.send(reply)
                }
            }
            self.isClosed.withLock { closed in
                closed = true
                Darwin.close(self.descriptor)
            }
            Task { await ended() }
        }
    }

    func shutdown() {
        isClosed.withLock { closed in
            if !closed { Darwin.shutdown(descriptor, SHUT_RDWR) }
        }
    }

    private func send(_ reply: Data) {
        isClosed.withLock { closed in
            guard !closed else { return }
            if !UnixSocket.write(descriptor, reply + Self.newline) { Darwin.shutdown(descriptor, SHUT_RDWR) }
        }
    }
}
