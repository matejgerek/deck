import DeckCore
import EventKit
import Foundation

enum CallLinkFinder {
    private static let redirectParameters: [String: String] = [
        "safelinks.protection.outlook.com": "url",
        "www.google.com": "q",
        "google.com": "q",
    ]

    static func find(in event: EKEvent) -> CallLink? {
        let texts = [event.url?.absoluteString, event.location, event.structuredLocation?.title, event.notes]
        return CallLink.detect(in: texts.map { $0.map(expand) })
    }

    static func expand(_ text: String) -> String {
        let decoded = text
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&#x3D;", with: "=")
            .replacingOccurrences(of: "&#61;", with: "=")
        let unwrapped = links(in: decoded).compactMap(unwrap).map(\.absoluteString)
        return ([decoded] + unwrapped).joined(separator: "\n")
    }

    private static func links(in text: String) -> [URL] {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else { return [] }
        return detector.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap(\.url)
    }

    private static func unwrap(_ url: URL) -> URL? {
        guard let host = url.host()?.lowercased(),
              let parameter = redirectParameters.first(where: { host == $0.key || host.hasSuffix("." + $0.key) })?.value,
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
              let value = items.first(where: { $0.name == parameter })?.value,
              let inner = URL(string: value), inner.scheme?.hasPrefix("http") == true else { return nil }
        return inner
    }
}
