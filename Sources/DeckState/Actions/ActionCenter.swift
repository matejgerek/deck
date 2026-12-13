import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class ActionCenter {
    public private(set) var toast: Toast?
    public internal(set) var canUndo = false
    @ObservationIgnored var current: UndoEntry?
    @ObservationIgnored var runs: [AgentRunID: RunUndo] = [:]
    @ObservationIgnored var isUndoingRun = false
    @ObservationIgnored private var retryEntry: RetryEntry?
    @ObservationIgnored private var hideTask: Task<Void, Never>?
    let timing: ActionTiming
    let activity: ActivityTracker

    public init(timing: ActionTiming = ActionTiming(), activity: ActivityTracker = ActivityTracker()) {
        self.timing = timing
        self.activity = activity
    }

    var isQuiet: Bool {
        isUndoingRun || ActivityOrigin.current?.run != nil
    }

    public func say(_ text: String) {
        guard !isQuiet else { return }
        show(Toast(text: text))
    }

    public func done(
        _ text: String,
        event: String? = nil,
        corr: String? = nil,
        undo: (@MainActor () -> Void)?
    ) {
        let step = undo.map { UndoStep(handler: $0, event: event, corr: corr, at: activity.now()) }
        if let run = ActivityOrigin.current?.run {
            record(step, in: run)
            return
        }
        guard let step else {
            say(text)
            return
        }
        replaceUndo(with: .single(step))
        show(Toast(text: text, action: .undo))
    }

    public func failed(_ text: String, event: String? = nil, retry: @escaping @MainActor () -> Void) {
        retryEntry = RetryEntry(handler: retry, event: event)
        if case .single? = current {
            current = nil
            canUndo = false
        }
        show(Toast(text: text, action: .retry), lasting: timing.toast * 2)
    }

    public func undo() {
        guard let entry = current else {
            say("Nothing to undo")
            return
        }
        current = nil
        canUndo = false
        switch entry {
        case let .single(step):
            var properties: [String: ActivityValue] = ["within_grace": .bool(isWithinGrace(step))]
            if let event = step.event { properties["undid"] = .string(event) }
            activity.log("action.undone", corr: step.corr, p: properties)
            step.handler()
        case let .run(id):
            undoRun(id)
        }
    }

    public func retry() {
        guard let entry = retryEntry else { return }
        retryEntry = nil
        dismiss()
        var properties: [String: ActivityValue] = [:]
        if let event = entry.event { properties["retried"] = .string(event) }
        activity.log("action.retried", p: properties)
        entry.handler()
    }

    public func dismiss() {
        hideTask?.cancel()
        toast = nil
    }

    public func register(in registry: CommandRegistry) {
        registry.register([
            Command(
                id: CommandID("actions.undo"),
                title: "Undo last change",
                shortcut: KeyShortcut(.character("z"), modifiers: .command),
                isAvailable: { [weak self] in self?.canUndo ?? false },
                perform: { [weak self] in self?.undo() }
            ),
            Command(
                id: CommandID("actions.retry"),
                title: "Retry",
                isAvailable: { [weak self] in self?.toast?.action == .retry },
                perform: { [weak self] in self?.retry() }
            ),
        ])
    }

    func replaceUndo(with entry: UndoEntry) {
        if let previous = current?.run, previous != entry.run, runs[previous]?.isFinished == true {
            runs[previous] = nil
        }
        current = entry
        canUndo = true
    }

    func show(_ toast: Toast, lasting: Duration? = nil) {
        self.toast = toast
        hideTask?.cancel()
        let limit = lasting ?? timing.toast
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: limit)
            guard !Task.isCancelled, let self, self.toast?.id == toast.id else { return }
            self.toast = nil
        }
    }

    private func isWithinGrace(_ step: UndoStep) -> Bool {
        step.event == "todo.completed" && activity.now().timeIntervalSince(step.at) < timing.grace.timeInterval
    }
}
