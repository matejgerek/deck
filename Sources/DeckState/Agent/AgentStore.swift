import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class AgentStore {
    public static let talkCommand = CommandID("agent.talk")
    public static let stopCommand = CommandID("agent.stop")

    public internal(set) var phase: AgentPhase = .idle
    public internal(set) var cursor: AgentCursor?
    public internal(set) var changes = 0

    let services: AgentServices
    let context: AgentContext
    let actions: ActionCenter
    let activity: ActivityTracker
    let timing: AgentTiming
    @ObservationIgnored var listening: AgentListening?
    @ObservationIgnored var run: AgentActiveRun?
    @ObservationIgnored var finishedRun: AgentRunID?
    @ObservationIgnored var steps: [AgentStep] = []
    @ObservationIgnored var stepShown: ContinuousClock.Instant?
    @ObservationIgnored var stepTimer: Task<Void, Never>?
    @ObservationIgnored var drained: [CheckedContinuation<Void, Never>] = []
    @ObservationIgnored var lingerTask: Task<Void, Never>?
    @ObservationIgnored var listenCount = 0
    @ObservationIgnored var dictationQueue: Task<Void, Never>?

    public init(
        services: AgentServices,
        context: AgentContext,
        actions: ActionCenter,
        focus: FocusModel,
        activity: ActivityTracker,
        timing: AgentTiming = AgentTiming()
    ) {
        self.services = services
        self.context = context
        self.actions = actions
        self.activity = activity
        self.timing = timing
        focus.onDismiss { [weak self] in self?.overlayDismissed() }
    }

    public var isListening: Bool {
        if case .listening = phase { return true }
        return false
    }

    public var isRunning: Bool {
        run != nil && phase.isBusy && !isListening
    }

    public var canUndoRun: Bool {
        _ = actions.canUndo
        guard let finishedRun else { return false }
        return actions.current?.run == finishedRun
    }

    public var shownPhase: AgentPhase {
        switch phase {
        case let .done(summary) where summary.undoable && !canUndoRun: .idle
        case let .failed(_, undoable) where undoable && !canUndoRun: .idle
        default: phase
        }
    }

    public func talkPressed() {
        guard !isListening else { return }
        if let refusal = refusal() {
            show(.failed(refusal, undoable: false))
            return
        }
        if run != nil { endRun(.cancelled, reply: nil) }
        beginListening()
    }

    public func talkReleased() {
        guard isListening, var session = listening, !session.isReleased else { return }
        session.isReleased = true
        listening = session
        let id = session.id
        Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(for: self.timing.tail)
            await self.endListening(id)
        }
    }

    public func stop() {
        if isListening {
            cancelListening()
        } else if run != nil {
            let ended = endRun(.cancelled, reply: nil)
            let text = ended.made.count < 1 ? "Nothing changed." : "\(AgentText.count(ended.made.count, "change")) so far."
            show(.done(AgentSummary(head: "Stopped.", text: text, undoable: ended.undoable, note: ended.note)))
        }
    }

    public func undo() {
        guard canUndoRun else { return }
        actions.undo()
        show(.idle)
    }

    public func isLive(_ run: AgentRunID) -> Bool {
        self.run?.id == run
    }

    func show(_ next: AgentPhase) {
        lingerTask?.cancel()
        phase = next
        switch next {
        case .done, .failed:
            lingerTask = Task { [weak self] in
                guard let self else { return }
                try? await Task.sleep(for: self.timing.linger)
                guard !Task.isCancelled, self.phase == next else { return }
                self.phase = .idle
            }
        case .idle, .listening, .thinking, .working:
            break
        }
    }

    private func refusal() -> String? {
        if !context.isEnabled() { return "Voice commands are off. Turn them on in Settings." }
        if context.isRecording() { return "Voice commands are off while recording." }
        return nil
    }

    private func overlayDismissed() {
        if isListening { cancelListening() }
    }
}
