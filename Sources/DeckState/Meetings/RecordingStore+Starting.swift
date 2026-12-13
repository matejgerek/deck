import DeckCore
import Foundation

extension RecordingStore {
    @discardableResult
    public func resumeInterrupted(within window: Duration = .seconds(3 * 3_600)) async -> Int {
        guard case .idle = phase, lateStart == nil else { return 0 }
        let pipeline = pipeline
        guard let meetings = try? await Deadline.run(within: timeout, { try await pipeline.meetings() }) else { return 0 }
        let interrupted = meetings.filter { $0.state == .recording }.sorted { $0.start > $1.start }
        let limit = now().addingTimeInterval(-TimeInterval(window.components.seconds))
        let resumable = interrupted.first { $0.start > limit && $0.hasRecordedAudio }
        for meeting in interrupted where meeting.id != resumable?.id {
            if meeting.hasRecordedAudio {
                logRecovered(meeting, action: "processed")
                Task { await pipeline.process(meeting.id) }
            } else {
                logRecovered(meeting, action: "discarded")
                discardEmpty(meeting.id)
            }
        }
        guard let meeting = resumable else { return interrupted.count }
        logRecovered(meeting, action: "resumed")
        startVia = "resume"
        startRequested = now()
        let session = RecordingSession(
            title: meeting.title, event: meeting.event, people: meeting.people, meeting: meeting.id, started: meeting.start
        )
        phase = .recording(session)
        status = RecordingStatus(isRecording: true)
        starting = Task { [weak self] in
            await self?.startRecorder(session, into: meeting.audioFolder, resuming: true)
        }
        return interrupted.count
    }

    public func record(_ event: CalendarEvent) {
        guard canRecord else { return }
        if case .prompt = phase {
            closePrompt("recorded")
        }
        begin(session(for: event), via: "join")
    }

    public var recordingEvent: EventID? {
        guard case let .recording(session) = phase else { return nil }
        return session.event
    }

    func startRecorder(_ session: RecordingSession, into folder: URL, resuming: Bool = false) async {
        guard let meeting = session.meeting else { return }
        let recorder = recorder
        let startTimeout = startTimeout
        let start = Task { try await recorder.start(into: folder) }
        do {
            try await Deadline.run(within: startTimeout) { try await start.value }
            logStarted(session, error: nil)
        } catch let error as TimeoutError {
            // The recorder can't be cancelled mid-start; keep the start so a late success is tracked, never orphaned.
            StateLog.state.error("Recording is still starting after \(startTimeout, privacy: .public); it joins when ready")
            lateStart = (session, start)
            await startFailed(error)
            Task { [weak self] in
                let result = await start.result
                self?.lateStartFinished(result, session: session, resuming: resuming)
            }
        } catch {
            await startFailed(error)
            cleanUp(meeting, resuming: resuming)
        }
    }

    func startFailed(_ error: any Error) async {
        StateLog.state.error("Recording didn't start: \(String(describing: error), privacy: .public)")
        if let session = phase.session { logStarted(session, error: error) }
        let health = await recorder.health
        self.health = health
        failStart(error, health: health)
    }

    func rejoin(_ session: RecordingSession, waitingFor start: Task<Void, any Error>) {
        StateLog.state.notice("A recording is still starting; showing it instead of starting another")
        leavePrompt()
        phase = .recording(session)
        status = RecordingStatus(isRecording: true)
        levels = levels.map { _ in 0 }
        starting = Task { _ = await start.result }
    }

    private func lateStartFinished(_ result: Result<Void, any Error>, session: RecordingSession, resuming: Bool) {
        lateStart = nil
        guard let meeting = session.meeting else { return }
        switch result {
        case .success:
            switch phase {
            case let .recording(current) where current.meeting == meeting:
                return
            case let .processing(current, _) where current.meeting == meeting:
                return
            case .idle, .prompt, .recording, .processing, .ready, .failed:
                StateLog.state.notice("A slow recording start finished; tracking the recording again")
                leavePrompt()
                phase = .recording(session)
                status = RecordingStatus(isRecording: true)
            }
        case let .failure(error):
            if case let .recording(current) = phase, current.meeting == meeting {
                failStart(error, health: health)
            }
            cleanUp(meeting, resuming: resuming)
        }
    }

    private func cleanUp(_ meeting: MeetingID, resuming: Bool) {
        if resuming {
            let pipeline = pipeline
            Task { await pipeline.process(meeting) }
        } else {
            discardEmpty(meeting)
        }
    }

    func discardEmpty(_ meeting: MeetingID) {
        let pipeline = pipeline
        Task {
            await pipeline.process(meeting)
            do {
                _ = try await pipeline.discard(meeting)
            } catch {
                StateLog.state.error("Couldn't remove an empty meeting: \(String(describing: error), privacy: .public)")
            }
        }
    }
}
