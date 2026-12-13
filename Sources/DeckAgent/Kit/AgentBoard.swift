import DeckState
import Foundation

@MainActor
public struct AgentBoard {
    public var today: TodayStore
    public var schedule: ScheduleStore
    public var blocks: TimeBlockStore
    public var panel: MeetingPanelStore
    public var recording: RecordingStore
    public var focus: FocusModel

    public init(
        today: TodayStore,
        schedule: ScheduleStore,
        blocks: TimeBlockStore,
        panel: MeetingPanelStore,
        recording: RecordingStore,
        focus: FocusModel
    ) {
        self.today = today
        self.schedule = schedule
        self.blocks = blocks
        self.panel = panel
        self.recording = recording
        self.focus = focus
    }

    var meetings: MeetingsStore { panel.meetings }
}
