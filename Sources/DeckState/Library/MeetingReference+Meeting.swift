import DeckCore
import Foundation

extension MeetingReference {
    public init(meeting: Meeting) {
        self.init(title: meeting.title, id: meeting.id)
    }
}
