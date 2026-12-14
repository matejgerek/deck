import DeckCore
import EventKit
import Foundation

enum CallLinkFinder {
    private static let redirectParameters: [String: String] = [
        "safelinks.protection.outlook.com": "url",
        "www.google.com": "q",
        "google.com": "q",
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
            .replacingOccurrences(of: "&#x3D;", with: "=")
            .replacingOccurrences(of: "&#61;", with: "=")
        let urls = detector.matches(in: decoded, range: NSRange(decoded.startIndex..., in: decoded)).compactMap(\.url)
        if let direct = urls.lazy.compactMap(CallLink.init(url:)).first { return direct }
        return urls.lazy.compactMap(unwrap).compactMap(CallLink.init(url:)).first
    }

    private static func mayHoldCall(_ text: String) -> Bool {
        let lowered = text.lowercased()
        return hostHints.contains { lowered.contains($0) }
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
