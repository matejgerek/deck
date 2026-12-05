import Foundation
import Observation

@MainActor
@Observable
public final class ActionCenter {
    public private(set) var toast: Toast?
    public private(set) var canUndo = false
    @ObservationIgnored private var undoHandler: (@MainActor () -> Void)?
    @ObservationIgnored private var retryHandler: (@MainActor () -> Void)?
    @ObservationIgnored private var hideTask: Task<Void, Never>?
    private let timing: ActionTiming

    public init(timing: ActionTiming = ActionTiming()) {
        self.timing = timing
    }

    public func say(_ text: String) {
        show(Toast(text: text))
    }

    public func done(_ text: String, undo: @escaping @MainActor () -> Void) {
        undoHandler = undo
        canUndo = true
        show(Toast(text: text, action: .undo))
    }

    public func failed(_ text: String, retry: @escaping @MainActor () -> Void) {
        retryHandler = retry
        undoHandler = nil
        canUndo = false
        show(Toast(text: text, action: .retry), lasting: timing.toast * 2)
    }

    public func undo() {
        guard let handler = undoHandler else {
            say("Nothing to undo")
            return
        }
        undoHandler = nil
        canUndo = false
        handler()
    }

    public func retry() {
        guard let handler = retryHandler else { return }
        retryHandler = nil
        dismiss()
        handler()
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

    private func show(_ toast: Toast, lasting: Duration? = nil) {
        self.toast = toast
        hideTask?.cancel()
        let limit = lasting ?? timing.toast
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: limit)
            guard !Task.isCancelled, let self, self.toast?.id == toast.id else { return }
            self.toast = nil
        }
    }
}
