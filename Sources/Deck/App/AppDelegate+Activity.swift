import AppKit
import DeckAgent
import DeckCore
import DeckState

extension AppDelegate {
    func makeActivity(composition: Composition, focus: FocusModel) -> (ActivityTracker, RecentMoves) {
        let info = Bundle.main.infoDictionary ?? [:]
        let moves = RecentMoves(log: composition.activityLog)
        activityLog = composition.activityLog
        let tracker = ActivityTracker(
            recorder: moves,
            focus: focus,
            firstSequence: composition.firstSequence,
            appVersion: info["CFBundleShortVersionString"] as? String ?? "",
            build: info["CFBundleVersion"] as? String ?? "",
            flavor: BuildFlavor.isDevelopment ? "dev" : "release"
        )
        activity = tracker
        return (tracker, moves)
    }

    static func logLaunch(_ activity: ActivityTracker?, firstLaunch: Bool, recovered: Int) async {
        guard let activity else { return }
        var properties: [String: ActivityValue] = [
            "first_launch": .bool(firstLaunch),
            "login_item": .bool(LoginItem().state == .enabled),
            "recordings_recovered": .int(recovered),
        ]
        for permission in await PermissionReader.current() {
            let key = "perm_" + permission.kind.rawValue.replacingOccurrences(of: "-", with: "_")
            properties[key] = .string(permission.state.rawValue)
        }
        activity.log("app.launched", .system, p: properties)
    }

    static func overlayContext(board: Board, meetings: MeetingsWiring) -> [String: ActivityValue] {
        var properties: [String: ActivityValue] = ["recording": .bool(meetings.recording.isRecording)]
        switch board.schedule.nowStatus {
        case .inMeeting?:
            properties["now_state"] = "in_meeting"
        case let .free(_, minutes)?:
            properties["now_state"] = "free"
            properties["minutes_to_next"] = .int(minutes)
        case .clear?, nil:
            properties["now_state"] = "clear"
        }
        if let list = board.today.currentList { properties["open_todos"] = .int(list.openCount) }
        let pending = meetings.meetings.groups.reduce(0) { count, group in
            count + group.suggestions.filter { meetings.meetings.display($0) == .pending }.count
        }
        properties["pending_suggestions"] = .int(pending)
        return properties
    }
}
