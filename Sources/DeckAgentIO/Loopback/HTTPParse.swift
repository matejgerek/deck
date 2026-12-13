import Foundation

enum HTTPParse {
    case incomplete
    case request(HTTPRequest)
    case failure(status: Int)

    static let headerLimit = 16 * 1024
    static let bodyLimit = 1024 * 1024
    private static let singletons: Set<String> = ["content-length", "host", "authorization", "origin"]

    static func next(from buffer: inout Data) -> HTTPParse {
        guard let end = buffer.firstRange(of: Data("\r\n\r\n".utf8)) else {
            return buffer.count > headerLimit ? .failure(status: 400) : .incomplete
        }
        guard end.lowerBound - buffer.startIndex <= headerLimit,
              let head = String(data: buffer[buffer.startIndex..<end.lowerBound], encoding: .utf8) else {
            return .failure(status: 400)
        }
        let lines = head.components(separatedBy: "\r\n")
        let parts = lines[0].split(separator: " ", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[2] == "HTTP/1.1", !parts[0].isEmpty, parts[1].hasPrefix("/") else {
            return .failure(status: 400)
        }
        guard let headers = parseHeaders(lines.dropFirst()), headers["transfer-encoding"] == nil else {
            return .failure(status: 400)
        }
        var length = 0
        if let declared = headers["content-length"] {
            guard !declared.isEmpty, declared.allSatisfy({ $0.isASCII && $0.isNumber }), let value = Int(declared) else {
                return .failure(status: 400)
            }
            guard value <= bodyLimit else { return .failure(status: 413) }
            length = value
        }
        let bodyStart = end.upperBound
        guard buffer.endIndex - bodyStart >= length else { return .incomplete }
        let body = Data(buffer[bodyStart..<(bodyStart + length)])
        buffer = Data(buffer[(bodyStart + length)...])
        return .request(HTTPRequest(method: String(parts[0]), path: String(parts[1]), headers: headers, body: body))
    }

    private static func parseHeaders(_ lines: ArraySlice<String>) -> [String: String]? {
        var headers: [String: String] = [:]
        for line in lines {
            guard let colon = line.firstIndex(of: ":"), line.first?.isWhitespace == false else { return nil }
            let name = line[..<colon].lowercased()
            guard !name.isEmpty, !name.contains(where: \.isWhitespace) else { return nil }
            let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            if let existing = headers[name] {
                guard !singletons.contains(name) else { return nil }
                headers[name] = existing + ", " + value
            } else {
                headers[name] = value
            }
        }
        return headers
    }
}
