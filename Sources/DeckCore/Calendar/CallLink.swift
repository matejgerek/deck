import Foundation

public struct CallLink: Hashable, Sendable, Codable {
    public var url: URL
    public var service: CallService

    public init(url: URL, service: CallService) {
        self.url = url
        self.service = service
    }

    public init?(url: URL) {
        guard let host = url.host()?.lowercased(),
              let service = CallService.allCases.first(where: { $0.matches(host: host, path: url.path(percentEncoded: false)) }) else {
            return nil
        }
        self.init(url: url, service: service)
    }

    private static let linkDetector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)

    public static func detect(in texts: [String?]) -> CallLink? {
        for text in texts.compactMap(\.self) where mayContainCallLink(text) {
            if let fast = fastExtract(in: text) { return fast }
            guard let detector = linkDetector else { continue }
            let range = NSRange(text.startIndex..., in: text)
            for match in detector.matches(in: text, range: range) {
                if let url = match.url, let link = CallLink(url: url) {
                    return link
                }
            }
        }
        return nil
    }

    private static func mayContainCallLink(_ text: String) -> Bool {
        let bytes = Array(text.utf8)
        guard bytes.count >= 7 else { return false }
        for index in 0..<(bytes.count - 2) where bytes[index] == UInt8(ascii: ".") {
            let first = bytes[index + 1] | 0x20
            let second = bytes[index + 2] | 0x20
            if first == UInt8(ascii: "u"), second == UInt8(ascii: "s") { return true }
            if first == UInt8(ascii: "c"), second == UInt8(ascii: "o"),
               index + 3 < bytes.count, (bytes[index + 3] | 0x20) == UInt8(ascii: "m") {
                return true
            }
        }
        return false
    }

    private static func fastExtract(in text: String) -> CallLink? {
        var search = text.startIndex
        while let scheme = text.range(of: "://", range: search..<text.endIndex) {
            var start = scheme.lowerBound
            while start > text.startIndex {
                let prev = text.index(before: start)
                let ch = text[prev]
                if ch.isASCII && (ch.isLetter || ch.isNumber || ch == "+" || ch == "-" || ch == ".") {
                    start = prev
                } else {
                    break
                }
            }
            var end = scheme.upperBound
            while end < text.endIndex {
                let ch = text[end]
                if ch.isWhitespace || ch == "\"" || ch == "'" || ch == "<" || ch == ">" || ch == ")" || ch == "]" {
                    break
                }
                end = text.index(after: end)
            }
            if let url = URL(string: String(text[start..<end])), let link = CallLink(url: url) {
                return link
            }
            search = end
        }
        return nil
    }
}
