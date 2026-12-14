import DeckCore
import Foundation

@MainActor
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
            refuse(withRecord: false)
            return
        }
        schedule.join(target.event, via: via)
    }

    public func joinAndRecord() {
        guard let target else {
            refuse(withRecord: true)
            return
        }
        schedule.join(target.event, via: via, withRecord: true)
        if !recording.isRecording {
            recording.record(target.event)
        }
    }

    private var via: String {
        ActivityOrigin.current?.source == .click ? "now_button" : "key_j"
    }

    private func refuse(withRecord: Bool) {
        schedule.activity.log(
            "event.joined",
            outcome: .failed,
            p: ["via": .string(via), "with_record": .bool(withRecord), "reason": "nothing_left"]
        )
        actions.say("Nothing left to join today")
    }

    public func stopRecording() {
        recording.stop()
    }

    public var commands: [Command] {
        [FocusLayer.board, .recordingPrompt].flatMap { layer in
            let suffix = layer == .board ? "" : ".prompt"
            return [
                Command(
                    id: CommandID("board.join" + suffix),
                    title: "Join the current or next meeting",
                    shortcut: KeyShortcut(.character("j")),
                    layer: layer,
                    showsInHints: layer == .recordingPrompt,
                    hintTitle: "Join",
                    perform: { [weak self] in self?.join() }
                ),
                Command(
                    id: CommandID("board.joinAndRecord" + suffix),
                    title: "Join and record the current or next meeting",
                    shortcut: KeyShortcut(.character("j"), modifiers: .shift),
                    layer: layer,
                    showsInHints: layer == .recordingPrompt,
                    hintTitle: "Join & record",
                    perform: { [weak self] in self?.joinAndRecord() }
                ),
            ]
        }
    }
}
