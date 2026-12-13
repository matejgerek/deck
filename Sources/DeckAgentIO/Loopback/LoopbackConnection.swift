import Foundation
import Network

struct LoopbackConnection {
    let connection: NWConnection
    let port: UInt16
    let server: LoopbackServer

    func serve() async {
        var buffer = Data()
        while !Task.isCancelled {
            switch HTTPParse.next(from: &buffer) {
            case .incomplete:
                guard let chunk = await receive() else { return connection.cancel() }
                buffer.append(chunk)
            case .failure(let status):
                await send(HTTPResponse(status: status, close: true))
                return connection.cancel()
            case .request(let request):
                guard var response = await respond(to: request) else { return connection.cancel() }
                response.close = response.close || request.wantsClose
                await send(response)
                if response.close { return connection.cancel() }
            }
        }
    }

    private func respond(to request: HTTPRequest) async -> HTTPResponse? {
        guard request.headers["origin"] == nil, isLoopbackHost(request.headers["host"]) else {
            return HTTPResponse(status: 403, close: true)
        }
        guard request.path == "/mcp" else { return HTTPResponse(status: 404, close: true) }
        guard request.method == "POST" else { return HTTPResponse(status: 405) }
        guard let grant = await server.authorize(request.headers["authorization"]) else {
            return HTTPResponse(status: 401, close: true)
        }
        guard let handler = server.currentHandler() else { return HTTPResponse(status: 503, close: true) }
        let answer = await handler(grant.run, request.body)
        guard await server.isLive(grant) else { return nil }
        guard let answer else { return HTTPResponse(status: 202) }
        return HTTPResponse(status: 200, body: answer)
    }

    private func isLoopbackHost(_ host: String?) -> Bool {
        guard let host = host?.lowercased() else { return false }
        return host == "127.0.0.1:\(port)" || host == "localhost:\(port)"
    }

    private func receive() async -> Data? {
        await withCheckedContinuation { continuation in
            connection.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { data, _, _, error in
                guard let data, !data.isEmpty, error == nil else { return continuation.resume(returning: nil) }
                continuation.resume(returning: data)
            }
        }
    }

    private func send(_ response: HTTPResponse) async {
        await withCheckedContinuation { continuation in
            connection.send(content: response.encoded, completion: .contentProcessed { _ in
                continuation.resume()
            })
        }
    }
}
