import Foundation

public enum CallService: String, Hashable, Sendable, Codable, CaseIterable {
    case googleMeet
    case zoom
    case teams
    case slack
    case webex

    func matches(host: String, path: String) -> Bool {
        switch self {
        case .googleMeet: host == "meet.google.com"
        case .zoom: host == "zoom.us" || host.hasSuffix(".zoom.us")
        case .teams: host == "teams.microsoft.com" || host == "teams.live.com"
        case .slack: (host == "app.slack.com" || host.hasSuffix(".slack.com")) && path.contains("/huddle")
        case .webex: host.hasSuffix(".webex.com")
        }
    }
}
