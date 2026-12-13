import DeckCore
import Foundation

extension MeetingPanelStore {
    func logOpen(_ detail: MeetingDetail, via: MeetingOpenVia) {
        let meeting = detail.meeting
        var properties: [String: ActivityValue] = [
            "via": .string(via.rawValue),
            "state": .string(meeting.state.activityName),
            "pending_suggestions": .int(detail.suggestions.isEmpty ? meeting.pendingSuggestions : pendingCount(in: detail)),
        ]
        if meeting.state == .ready, let minutes = meeting.minutesSinceEnd(at: activity.now()) {
            properties["since_ready_min"] = .int(minutes)
        }
        activity.log("meeting.opened", target: .meeting(meeting.id), label: meeting.title, p: properties)
    }

    func logTab() {
        guard let id = detail?.meeting.id else { return }
        activity.log("meeting.tab_shown", target: .meeting(id), p: ["tab": tab == .summary ? "summary" : "transcript"])
    }

    func logCopy(_ what: String) {
        guard let id = detail?.meeting.id else { return }
        activity.log("meeting.copied", target: .meeting(id), p: ["what": .string(what)])
    }

    private func pendingCount(in detail: MeetingDetail) -> Int {
        detail.suggestions.filter { meetings.display($0) == .pending }.count
    }
}
