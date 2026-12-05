import AppKit
import DeckState

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let options: LaunchOptions
    private var overlay: OverlayController?
    private var hotKey: GlobalHotKey?

    init(options: LaunchOptions) {
        self.options = options
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let composition = Composition.make(options: options)
        let focus = FocusModel()
        let registry = CommandRegistry(focus: focus)
        let today = TodayStore(provider: composition.todos)
        let schedule = ScheduleStore(provider: composition.calendar, now: composition.now)
        let overlay = OverlayController(
            focus: focus,
            registry: registry,
            content: OverlayContent.make(registry: registry, today: today, schedule: schedule)
        )
        self.overlay = overlay
        ShellCommands.register(in: registry, focus: focus, hide: { overlay.hide() }, openSettings: {}, quit: { NSApp.terminate(nil) })

        let hotKey = GlobalHotKey { overlay.toggle() }
        if hotKey.register(.standard) {
            AppLog.app.notice("Hotkey registered: \(HotKey.standard.label, privacy: .public)")
        } else {
            AppLog.app.error("Hotkey \(HotKey.standard.label, privacy: .public) could not be registered")
        }
        self.hotKey = hotKey

        Task {
            await composition.prepare()
            today.start()
            schedule.start()
        }
        if options.fixtures != nil, BuildFlavor.isDevelopment {
            overlay.show()
        }
    }
}
