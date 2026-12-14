import DeckCore
import EventKit
import Foundation

enum CallLinkFinder {
    private static let redirectParameters: [String: [String]] = [
        "safelinks.protection.outlook.com": ["url"],
        "www.google.com": ["q", "url"],
        "google.com": ["q", "url"],
    ]

    private static let hostHints = [
        "meet.google", "zoom.us", "teams.microsoft", "teams.live", "slack.com", "webex.com", "safelinks.protection", "google.com",
    ]

    nonisolated(unsafe) private static let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)

    static func find(in event: EKEvent) -> CallLink? {
        let fields: [() -> String?] = [
            { event.url?.absoluteString }, { event.location }, { event.structuredLocation?.title }, { event.notes },
        ]
        for field in fields {
            if let text = field(), let link = link(in: text) { return link }
        }
        return nil
    }

    static func link(in text: String) -> CallLink? {
        guard !text.isEmpty, mayHoldCall(text), let detector else { return nil }
        let decoded = text
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&#38;", with: "&")
            .replacingOccurrences(of: "&#x26;", with: "&", options: .caseInsensitive)
            .replacingOccurrences(of: "&#x3D;", with: "=", options: .caseInsensitive)
            .replacingOccurrences(of: "&#61;", with: "=")
        let urls = detector.matches(in: decoded, range: NSRange(decoded.startIndex..., in: decoded)).compactMap(\.url)
        if let direct = urls.lazy.compactMap(CallLink.init(url:)).first { return direct }
        return urls.lazy.compactMap(unwrapped).first
    }

    // Links can be wrapped more than once, such as a Google redirect inside an Outlook safelink.
    private static func unwrapped(_ url: URL) -> CallLink? {
        var current = url
        for _ in 0..<4 {
            guard let next = unwrap(current) else { return nil }
            if let link = CallLink(url: next) { return link }
            current = next
        }
        return nil
    }

    private static func mayHoldCall(_ text: String) -> Bool {
        let lowered = text.lowercased()
        return hostHints.contains { lowered.contains($0) }
    }

    private static func unwrap(_ url: URL) -> URL? {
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
