import AppKit
import Carbon.HIToolbox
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
        let today = TodayStore(provider: composition.todos)
        let schedule = ScheduleStore(provider: composition.calendar, now: composition.now)
        let overlay = OverlayController(today: today, schedule: schedule)
        self.overlay = overlay

        let hotKey = GlobalHotKey { overlay.toggle() }
        if hotKey.register(keyCode: UInt32(kVK_ANSI_O), modifiers: UInt32(cmdKey | shiftKey)) {
            AppLog.app.notice("Hotkey registered: cmd+shift+O")
        } else {
            AppLog.app.error("Hotkey cmd+shift+O could not be registered")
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
