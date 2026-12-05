import DeckCore
import Foundation

public struct MeetingsDigest: Hashable, Sendable {
    public var meetings: [Meeting]
    public var details: [MeetingID: MeetingDetail]
    public var now: Date

    public init(meetings: [Meeting], details: [MeetingID: MeetingDetail], now: Date) {
        self.meetings = meetings
        self.details = details
        self.now = now
    }
}
