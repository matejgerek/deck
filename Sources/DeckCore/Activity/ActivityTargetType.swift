import Foundation

public enum ActivityTargetType: String, Hashable, Sendable, Codable {
    case todo
    case project
    case area
    case heading
    case event
    case meeting
    case suggestion
    case gap
    case setting
}
