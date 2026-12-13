import AppKit
import Carbon.HIToolbox
import DeckState

@MainActor
final class AgentKeyMonitor {
    private let agent: AgentStore
    private let registry: CommandRegistry
    private var monitor: Any?
    private var resignObserver: (any NSObjectProtocol)?
    private var holdsTalkKey = false

    init(agent: AgentStore, registry: CommandRegistry) {
        self.agent = agent
        self.registry = registry
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .flagsChanged]) { [weak self] event in
            let type = event.type
            let code = Int(event.keyCode)
            let isRepeat = type == .keyDown && event.isARepeat
            let command = event.modifierFlags.contains(.command)
            let swallow = MainActor.assumeIsolated {
                self?.handle(type, code: code, isRepeat: isRepeat, command: command) ?? false
            }
            return swallow ? nil : event
        }
        resignObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard notification.object is OverlayPanel else { return }
            MainActor.assumeIsolated { self?.release() }
        }
    }

    // keyUp(D) never reaches the window while ⌘ is held; this monitor sees it before AppKit drops it.
    private func handle(_ type: NSEvent.EventType, code: Int, isRepeat: Bool, command: Bool) -> Bool {
        switch type {
        case .keyDown where code == kVK_ANSI_D:
            if isRepeat { return holdsTalkKey }
            holdsTalkKey = command
            return false
        case .keyDown where code == kVK_Escape && agent.isListening:
            registry.perform(AgentStore.stopCommand, source: .key)
            return true
        case .keyUp where code == kVK_ANSI_D:
            if holdsTalkKey { release() }
            return false
        case .flagsChanged where !command:
            if agent.isListening { agent.talkReleased() }
            return false
        default:
            return false
        }
    }

    private func release() {
        holdsTalkKey = false
        agent.talkReleased()
    }
}
