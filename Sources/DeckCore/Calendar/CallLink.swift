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

    public static func detect(in texts: [String?]) -> CallLink? {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else {
            return nil
        }
        for text in texts.compactMap(\.self) where !text.isEmpty {
            let range = NSRange(text.startIndex..., in: text)
            for match in detector.matches(in: text, range: range) {
                if let url = match.url, let link = CallLink(url: url) {
                    return link
                }
            }
        }
        return nil
    }
}
