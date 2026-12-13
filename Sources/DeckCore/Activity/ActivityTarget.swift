import Foundation

public struct ActivityTarget: Hashable, Sendable, Codable {
    public var type: ActivityTargetType
    public var id: String

    public init(type: ActivityTargetType, id: String) {
        self.type = type
        self.id = id
    }

    public static func todo(_ id: TodoID) -> ActivityTarget { ActivityTarget(type: .todo, id: id.rawValue) }
    public static func project(_ id: ProjectID) -> ActivityTarget { ActivityTarget(type: .project, id: id.rawValue) }
    public static func area(_ id: AreaID) -> ActivityTarget { ActivityTarget(type: .area, id: id.rawValue) }
    public static func heading(_ id: HeadingID) -> ActivityTarget { ActivityTarget(type: .heading, id: id.rawValue) }
    public static func event(_ id: EventID) -> ActivityTarget { ActivityTarget(type: .event, id: id.rawValue) }
    public static func meeting(_ id: MeetingID) -> ActivityTarget { ActivityTarget(type: .meeting, id: id.rawValue) }
    public static func setting(_ key: String) -> ActivityTarget { ActivityTarget(type: .setting, id: key) }

    public static func suggestion(_ index: Int, of meeting: MeetingID) -> ActivityTarget {
        ActivityTarget(type: .suggestion, id: "\(meeting.rawValue)#\(index)")
    }
}
