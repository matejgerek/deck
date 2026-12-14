import DeckCore
import EventKit
import Foundation

enum CallLinkFinder {
    private static let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
    private static let redirectParameters: [String: [String]] = [
        "safelinks.protection.outlook.com": ["url"],
        "www.google.com": ["q", "url"],
        "google.com": ["q", "url"],
    ]

    static func find(in event: EKEvent) -> CallLink? {
        if let url = event.url, let link = matchOrUnwrap(url) { return link }
        let fields = [event.location, event.structuredLocation?.title, event.notes]
        for text in fields.compactMap(\.self) where text.contains(".") {
            let decoded = decodeEntities(text)
            for url in links(in: decoded) {
                if let link = matchOrUnwrap(url) { return link }
            }
        }
        return nil
    }

    static func expand(_ text: String) -> String {
        let decoded = decodeEntities(text)
        let unwrapped = links(in: decoded).compactMap(unwrapFully).map(\.absoluteString)
        return ([decoded] + unwrapped).joined(separator: "\n")
    }

    private static func decodeEntities(_ text: String) -> String {
        guard text.contains("&") else { return text }
        return text
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&#38;", with: "&")
            .replacingOccurrences(of: "&#x26;", with: "&", options: .caseInsensitive)
            .replacingOccurrences(of: "&#x3D;", with: "=", options: .caseInsensitive)
            .replacingOccurrences(of: "&#61;", with: "=")
    }

    private static func links(in text: String) -> [URL] {
        guard let detector else { return [] }
        return detector.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap(\.url)
    }

    private static func matchOrUnwrap(_ url: URL) -> CallLink? {
        if let direct = CallLink(url: url) { return direct }
        var current = url
        for _ in 0..<4 {
            guard let next = unwrapOnce(current) else { return nil }
            if let link = CallLink(url: next) { return link }
            current = next
        }
        return nil
    }

    private static func unwrapFully(_ url: URL) -> URL? {
        var current = url
        var found: URL?
        for _ in 0..<4 {
            guard let next = unwrapOnce(current) else { break }
            found = next
            current = next
        }
        return found
    }

    private static func unwrapOnce(_ url: URL) -> URL? {
        guard let host = url.host()?.lowercased(),
              let parameters = redirectParameters.first(where: { host == $0.key || host.hasSuffix("." + $0.key) })?.value,
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else { return nil }
        for parameter in parameters {
            if let value = items.first(where: { $0.name == parameter })?.value,
               let inner = URL(string: value), inner.scheme?.hasPrefix("http") == true {
                return inner
            }
        }
        return nil
    }
}
