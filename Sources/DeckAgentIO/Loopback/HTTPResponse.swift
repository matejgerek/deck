import Foundation

struct HTTPResponse {
    var status: Int
    var body = Data()
    var close = false

    var encoded: Data {
        var head = "HTTP/1.1 \(status) \(reason)\r\n"
        if !body.isEmpty { head += "Content-Type: application/json\r\n" }
        if status == 405 { head += "Allow: POST\r\n" }
        head += "Content-Length: \(body.count)\r\n"
        head += "Connection: \(close ? "close" : "keep-alive")\r\n\r\n"
        return Data(head.utf8) + body
    }

    private var reason: String {
        switch status {
        case 200: "OK"
        case 202: "Accepted"
        case 400: "Bad Request"
        case 401: "Unauthorized"
        case 403: "Forbidden"
        case 404: "Not Found"
        case 405: "Method Not Allowed"
        case 413: "Content Too Large"
        default: "Service Unavailable"
        }
    }
}
