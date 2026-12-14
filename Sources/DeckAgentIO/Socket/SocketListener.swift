import Foundation

final class SocketListener: Sendable {
    private static let backlog: Int32 = 16

    private let source: any DispatchSourceRead
    private let path: String

    private init(source: any DispatchSourceRead, path: String) {
        self.source = source
        self.path = path
    }

    static func open(path: String, queue: DispatchQueue, accept: @escaping @Sendable (Int32) -> Void) -> SocketListener? {
        guard let socket = UnixSocket.make() else { return nil }
        guard fcntl(socket, F_SETFL, O_NONBLOCK) == 0,
              UnixSocket.bind(socket, to: path),
              chmod(path, 0o600) == 0,
              listen(socket, backlog) == 0 else {
            let problem = String(cString: strerror(errno))
            AgentIOLog.logger.error("The agent socket couldn't listen: \(problem, privacy: .public)")
            Darwin.close(socket)
            unlink(path)
            return nil
        }
        let source = DispatchSource.makeReadSource(fileDescriptor: socket, queue: queue)
        source.setEventHandler {
            while true {
                let client = Darwin.accept(socket, nil, nil)
                guard client >= 0 else { return }
                _ = fcntl(client, F_SETFL, 0)
                UnixSocket.prepare(client)
                accept(client)
            }
        }
        source.setCancelHandler { Darwin.close(socket) }
        source.resume()
        return SocketListener(source: source, path: path)
    }

    func cancel() {
        source.cancel()
        unlink(path)
    }
}
