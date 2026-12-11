import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class RecordingTriggers {
    public private(set) var ending: RecordingEnding?
    public private(set) var callAppUsesMic = false

    private let schedule: ScheduleStore
    private let recording: RecordingStore
    private let focus: FocusModel
    private let micActivity: AsyncStream<Bool>
    private let timing: RecordingTriggerTiming
    private let now: @Sendable () -> Date
    @ObservationIgnored private var prompted: Set<EventID> = []
    @ObservationIgnored private var micSeen = false
    @ObservationIgnored private var micReleased: Date?
    @ObservationIgnored private var keptUntil: Date?
    @ObservationIgnored private var loops: [Task<Void, Never>] = []

    public init(
        schedule: ScheduleStore,
        recording: RecordingStore,
        focus: FocusModel,
        micActivity: AsyncStream<Bool>,
        timing: RecordingTriggerTiming = .standard,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.schedule = schedule
        self.recording = recording
        self.focus = focus
        self.micActivity = micActivity
        self.timing = timing
        self.now = now
        focus.onSummon { [weak self] in self?.restoreEndingFocus() }
    }

    public func start() {
        guard loops.isEmpty else { return }
        let interval = timing.interval
        let activity = micActivity
        loops = [
            Task { [weak self] in
                for await active in activity {
                    self?.callAppUsesMic = active
                }
            },
            Task { [weak self] in
                while !Task.isCancelled {
                    self?.check()
                    try? await Task.sleep(for: interval)
                }
            },
        ]
    }

    public func keepRecording() {
        guard ending != nil else { return }
        micSeen = false
        micReleased = nil
        keptUntil = now().addingTimeInterval(timing.snooze.timeInterval)
        endCountdown()
    }

    public func stopNow() {
        endCountdown()
        recording.stop()
    }

    func check() {
        let moment = now()
        switch recording.phase {
        case .idle, .ready, .failed:
            reset()
            promptIfStarting(at: moment)
        case let .recording(session):
            watch(session, at: moment)
        case .prompt, .processing:
            reset()
        }
    }

    private func promptIfStarting(at moment: Date) {
        let lead = timing.micLead.timeInterval
        let window = timing.startWindow.timeInterval
        let entry = (schedule.agenda?.entries ?? []).first { entry in
            let event = entry.event
            guard event.isMeeting, !entry.isDeclined, !event.isAllDay, !prompted.contains(event.id), event.end > moment else {
                return false
            }
            let starting = event.start <= moment && moment.timeIntervalSince(event.start) < window
            let joined = callAppUsesMic && event.start.addingTimeInterval(-lead) <= moment
            return starting || joined
        }
        guard let event = entry?.event else { return }
        prompted.insert(event.id)
        recording.prompt(for: event)
    }

    private func watch(_ session: RecordingSession, at moment: Date) {
        if callAppUsesMic {
            micSeen = true
            micReleased = nil
            if ending?.reason == .callEnded { endCountdown() }
        } else if micSeen, micReleased == nil {
            micReleased = moment
        }
        if let ending {
            if moment >= ending.deadline { stopNow() }
            return
        }
        // A call app still on the mic means the meeting is running late, not that the recording was forgotten.
        let overrun = micSeen ? timing.liveOverrun : timing.overrun
        if let released = micReleased, moment.timeIntervalSince(released) >= timing.micRelease.timeInterval {
            begin(.callEnded, at: moment)
        } else if let meetingEnd = endOfEvent(in: session),
                  moment >= meetingEnd.addingTimeInterval(overrun.timeInterval),
                  moment >= keptUntil ?? .distantPast {
            begin(.meetingOver, at: moment)
        }
    }

    private func begin(_ reason: RecordingEndingReason, at moment: Date) {
        ending = RecordingEnding(
            reason: reason,
            deadline: moment.addingTimeInterval(timing.countdown.timeInterval),
            length: timing.countdown
        )
        if focus.isPresented { restoreEndingFocus() }
    }

    private func endCountdown() {
        guard ending != nil else { return }
        ending = nil
        focus.remove(.recordingEnding)
    }

    private func reset() {
        endCountdown()
        micSeen = false
        micReleased = nil
        keptUntil = nil
    }

    private func endOfEvent(in session: RecordingSession) -> Date? {
        guard let id = session.event else { return nil }
        return schedule.shownDay?.events.first { $0.id == id }?.end
    }

    // Summoning the overlay resets every focus layer, which would hand R and Esc back to the board.
    private func restoreEndingFocus() {
        guard ending != nil, focus.layer != .recordingEnding else { return }
        focus.push(.recordingEnding)
    }
}
