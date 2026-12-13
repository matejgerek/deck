import DeckCore
import Foundation

extension MeetingPanelStore {
    public var isConfirmingDelete: Bool {
        detail != nil && focus.layer == .meetingDelete
    }

    public var deleteStopsProcessing: Bool {
        switch detail?.meeting.state {
        case .processing?, .queued?: true
        default: false
        }
    }

    public func requestDelete() {
        guard canDiscard, focus.layer == .meeting else { return }
        if detail?.meeting.state == .recording {
            actions?.say("Stop the recording first")
            return
        }
        focus.push(.meetingDelete)
    }

    public func cancelDelete() {
        focus.remove(.meetingDelete, cancelled: true)
    }

    public func confirmDelete() {
        guard isConfirmingDelete, let meeting = detail?.meeting else { return }
        let id = meeting.id
        focus.remove(.meetingDelete)
        let pipeline = pipeline
        let timeout = timeout
        Task { [weak self] in
            do {
                let trashed = try await Deadline.run(within: timeout) { try await pipeline.discard(id) }
                guard let self else { return }
                self.activity.log(
                    "meeting.deleted", target: .meeting(id), outcome: .ok, p: ["state": .string(meeting.state.activityName)]
                )
                self.close()
                self.actions?.done("Meeting deleted", event: "meeting.deleted") { [weak self] in self?.restore(id, from: trashed) }
            } catch {
                self?.activity.log(
                    "meeting.deleted", target: .meeting(id), outcome: ActivityError.outcome(error),
                    p: ["state": .string(meeting.state.activityName), "error": .string(ActivityError.code(error))]
                )
                self?.problem = "Couldn't move the meeting to the Trash"
            }
        }
    }

    private func restore(_ id: MeetingID, from trashed: URL?) {
        let pipeline = pipeline
        let timeout = timeout
        Task { [weak self] in
            do {
                try await Deadline.run(within: timeout) { try await pipeline.restore(id, from: trashed) }
                guard let self else { return }
                await self.meetings.refresh()
                self.actions?.say("Meeting restored")
                self.open(id, via: nil)
            } catch {
                self?.actions?.say("Couldn't restore the meeting. It's no longer in the Trash")
            }
        }
    }
}
