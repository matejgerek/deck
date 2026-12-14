import DeckState
import Foundation

@MainActor
public struct AgentBoard {
    public var today: TodayStore
    public var schedule: ScheduleStore
    public var panel: MeetingPanelStore
    public var recording: RecordingStore
    public var focus: FocusModel
    public var actions: ActionCenter

    public init(
        today: TodayStore,
        schedule: ScheduleStore,
        panel: MeetingPanelStore,
        recording: RecordingStore,
        focus: FocusModel,
        actions: ActionCenter
    ) {
        self.today = today
        self.schedule = schedule
        self.panel = panel
        self.recording = recording
        self.focus = focus
        self.actions = actions
    }

    var meetings: MeetingsStore { panel.meetings }
}
