import Foundation

public enum ProjectMutation: Hashable, Sendable, Codable {
    case complete
    case cancel
    case reopen
    case schedule(TodoSchedule)
    case edit(ProjectEdit)
    case move(toArea: AreaID?)
}
