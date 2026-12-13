import Foundation

public enum TodoPlace: Hashable, Sendable, Codable {
    case noProjectOrArea
    case area(AreaID)
    case project(ProjectID, heading: HeadingID? = nil)
}
