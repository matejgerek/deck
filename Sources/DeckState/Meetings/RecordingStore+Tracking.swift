import DeckCore
import Foundation

extension RecordingStore {
    func track() async {
        guard let meeting = trackedMeeting else { return }
        let pipeline = pipeline
        let timeout = timeout
        guard let detail = try? await Deadline.run(within: timeout, { try await pipeline.meeting(meeting) }) else {
            let known = try? await Deadline.run(within: timeout) { try await pipeline.meetings() }
            if let known, !known.contains(where: { $0.id == meeting }), trackedMeeting == meeting {
                phase = .idle
            }
            return
        }
        guard trackedMeeting == meeting, let session = phase.session else { return }
        let pending = detail.suggestions.filter { $0.state == .pending }.count
        switch detail.meeting.state {
        case .recording:
            return
        case let .queued(step), let .processing(step):
            phase = .processing(session, step)
        case .ready:
            if case .processing = phase { logReady(detail) }
            phase = .ready(session, suggestions: pending)
        case let .failed(step, reason):
            phase = .failed(session, .processing(step, reason: reason))
        }
    }

    var trackedMeeting: MeetingID? {
        switch phase {
        case let .processing(session, _), let .ready(session, _), let .failed(session, .processing):
            session.meeting
        case .idle, .prompt, .recording, .failed:
            nil
        }
    }
}
