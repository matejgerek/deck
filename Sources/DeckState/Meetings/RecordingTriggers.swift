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
    private let activity: ActivityTracker
    @ObservationIgnored private var prompted: Set<EventID> = []
    @ObservationIgnored private var micSeen = false
    @ObservationIgnored private var micReleased: Date?
    @ObservationIgnored private var keptUntil: Date?
    @ObservationIgnored private var quiet: QuietTracker
    @ObservationIgnored private var loops: [Task<Void, Never>] = []

    public init(
        schedule: ScheduleStore,
        recording: RecordingStore,
        focus: FocusModel,
        micActivity: AsyncStream<Bool>,
        timing: RecordingTriggerTiming = .standard,
        now: @escaping @Sendable () -> Date = { Date() },
        activity: ActivityTracker = ActivityTracker()
    ) {
        self.schedule = schedule
        self.recording = recording
        self.focus = focus
        self.micActivity = micActivity
        self.timing = timing
        self.now = now
        self.activity = activity
        quiet = QuietTracker(timing: timing)
        focus.onSummon { [weak self] in self?.restoreEndingFocus() }
    }

    public func start() {
        guard loops.isEmpty else { return }
        let activity = micActivity
        loops = [
            Task { [weak self] in
                for await active in activity {
                    self?.callAppUsesMic = active
                    self?.check()
                }
            },
            Task { [weak self] in
                while !Task.isCancelled {
                    self?.check()
                    guard let wait = self?.checkInterval else { return }
                    try? await Task.sleep(for: wait)
                }
            },
        ]
    }

    private var checkInterval: Duration {
        switch recording.phase {
        case .recording, .prompt: timing.interval
        case .idle, .processing, .ready, .failed: timing.idleInterval
        }
    }

    public func keepRecording() {
        guard ending != nil else { return }
        micSeen = false
        micReleased = nil
        keptUntil = now().addingTimeInterval(timing.snooze.timeInterval)
        endCountdown("kept")
    }

    public func stopNow() {
        guard ending != nil else {
            recording.stop()
            return
        }
        endCountdown("stopped_now")
        recording.stop(via: "countdown")
    }

    private func stopAutomatically(_ reason: RecordingEndingReason) {
        endCountdown("auto_stopped", automatic: true)
        recording.stop(via: reason == .callEnded ? "call_ended" : "quiet")
    }

    func check() {
        let moment = now()
        switch recording.phase {
        case .idle, .ready, .failed:
            reset()
            promptIfStarting(at: moment)
        case .recording:
            watch(at: moment)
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
        guard let entry else { return }
        let event = entry.event
        prompted.insert(event.id)
        let starting = event.start <= moment && moment.timeIntervalSince(event.start) < window
        recording.prompt(for: event, trigger: starting ? "schedule" : "mic")
    }

    private func watch(at moment: Date) {
        if callAppUsesMic {
            micSeen = true
            micReleased = nil
            if ending?.reason == .callEnded { endCountdown("activity_resumed", automatic: true) }
        } else if micSeen, micReleased == nil {
            micReleased = moment
        }
        trackQuiet(at: moment)
        if let ending {
            if moment >= ending.deadline { stopAutomatically(ending.reason) }
            return
        }
        if let released = micReleased, moment.timeIntervalSince(released) >= timing.micRelease.timeInterval {
            begin(.callEnded, at: moment)
        } else if quiet.isDue(at: moment), moment >= keptUntil ?? .distantPast {
            begin(.quiet, at: moment)
        }
    }

    private func trackQuiet(at moment: Date) {
        let inConversation = recording.status.inConversation
        quiet.observe(inConversation: inConversation, at: moment)
        if inConversation, ending?.reason == .quiet { endCountdown("activity_resumed", automatic: true) }
    }

    private func begin(_ reason: RecordingEndingReason, at moment: Date) {
        ending = RecordingEnding(
            reason: reason,
            deadline: moment.addingTimeInterval(timing.countdown.timeInterval),
            length: timing.countdown
        )
        if focus.isPresented { restoreEndingFocus() }
    }

    private func endCountdown(_ result: String? = nil, automatic: Bool = false) {
        guard let ending else { return }
        self.ending = nil
        if let result {
            activity.log(
                "recording.countdown_ended",
                automatic ? .system : .intent,
                p: ["reason": ending.reason == .callEnded ? "call_ended" : "quiet", "result": .string(result)]
            )
        }
        focus.remove(.recordingEnding, cancelled: result != "stopped_now")
    }

    private func reset() {
        endCountdown()
        micSeen = false
        micReleased = nil
        keptUntil = nil
        quiet = QuietTracker(timing: timing)
    }

    // Summoning the overlay resets every focus layer, which would hand R and Esc back to the board.
    private func restoreEndingFocus() {
        guard ending != nil, focus.layer != .recordingEnding else { return }
        focus.push(.recordingEnding)
    }
}
