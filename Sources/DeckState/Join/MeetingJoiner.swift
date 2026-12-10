import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class MeetingJoiner {
    private let schedule: ScheduleStore
    private let recording: RecordingStore
    private let actions: ActionCenter

    public init(schedule: ScheduleStore, recording: RecordingStore, actions: ActionCenter) {
        self.schedule = schedule
        self.recording = recording
        self.actions = actions
    }

    public var target: ScheduleEntry? { schedule.joinTarget }

    public func isRecording(_ event: EventID) -> Bool {
        recording.recordingEvent == event
    }

    public func join() {
        guard let target else {
            actions.say("Nothing left to join today")
            return
        }
        schedule.join(target.event)
    }

    public func joinAndRecord() {
        guard let target else {
            actions.say("Nothing left to join today")
            return
        }
        schedule.join(target.event)
        if !recording.isRecording {
            recording.record(target.event)
        }
    }

    public func stopRecording() {
        recording.stop()
    }

    public var commands: [Command] {
        [
            Command(
                id: CommandID("board.join"),
                title: "Join the current or next meeting",
                shortcut: KeyShortcut(.character("j")),
                isAvailable: { [weak self] in self?.target != nil },
                perform: { [weak self] in self?.join() }
            ),
            Command(
                id: CommandID("board.joinAndRecord"),
                title: "Join and record the current or next meeting",
                shortcut: KeyShortcut(.character("j"), modifiers: .shift),
                isAvailable: { [weak self] in self?.target != nil },
                perform: { [weak self] in self?.joinAndRecord() }
            ),
        ]
    }
}
