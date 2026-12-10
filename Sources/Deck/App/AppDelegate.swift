import AppKit
import DeckMeetings
import DeckState

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let options: LaunchOptions
    private var overlay: OverlayController?
    private var settingsWindow: SettingsWindowController?
    private var hotKey: GlobalHotKey?
    private var menu: MainMenu?
    private let hub = HubStatus()
    private var pendingLinks: [DeepLink] = []
    private var meetingsWiring: MeetingsWiring?
    private var pill: PillController?
    private var dayObserver: (any NSObjectProtocol)?

    init(options: LaunchOptions) {
        self.options = options
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard !Self.quitIfAnotherCopyIsRunning() else { return }
        let composition = Composition.make(options: options)
        let settings = AppSettings()
        let focus = FocusModel()
        let registry = CommandRegistry(focus: focus)
        let board = Board(
            todos: composition.todos,
            calendar: composition.calendar,
            focus: focus,
            registry: registry,
            blockCalendar: { settings.timeBlockCalendarID },
            opener: LinkOpener { [weak self] url in
                // Get out of the way so the app that opens the link comes to the front.
                self?.overlay?.hide(restoringFocus: false)
                NSWorkspace.shared.open(url)
            },
            now: composition.now
        )
        let meetings = makeMeetings(composition: composition, board: board, focus: focus, registry: registry)
        meetingsWiring = meetings
        let overlay = OverlayController(
            focus: focus,
            registry: registry,
            content: OverlayContent.make(registry: registry, focus: focus, board: board, meetings: meetings, now: composition.now)
        )
        let model = SettingsModel(
            settings: settings,
            calendar: composition.calendar,
            secrets: Keychain(),
            loginItem: LoginItem(),
            permissions: { await PermissionReader.current() },
            request: { await PermissionRequester.request($0) },
            claude: { ClaudeLocator.executable() },
            spending: { [pipeline = composition.pipeline] in await pipeline.spending() }
        )
        let hub = hub
        let settingsWindow = SettingsWindowController(model: model) { hub.report() }
        self.overlay = overlay
        pill = PillController(recording: meetings.recording, triggers: meetings.triggers, focus: focus, settings: settings)
        overlay.onDeckLink = { [weak self] link in self?.open(link) }
        overlay.onShow = { Self.reloadTodayIfUnavailable(board) }
        self.settingsWindow = settingsWindow

        installShell(registry: registry, focus: focus, overlay: overlay)

        watch(settings, model: model, overlay: overlay, settingsWindow: settingsWindow)

        LoginItem().applyDefaultOnce()
        hub.start()
        start(composition: composition, board: board, meetings: meetings, settings: settings)
        if options.fixtures != nil, BuildFlavor.isDevelopment {
            overlay.show()
        }
        let links = pendingLinks
        pendingLinks = []
        links.forEach(open)
    }

    private func makeMeetings(
        composition: Composition,
        board: Board,
        focus: FocusModel,
        registry: CommandRegistry
    ) -> MeetingsWiring {
        MeetingsWiring(
            recorder: composition.recorder,
            pipeline: composition.pipeline,
            todos: composition.todos,
            board: board,
            focus: focus,
            registry: registry,
            copier: TextCopier { text in
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(text, forType: .string)
            },
            leave: { [weak self] in self?.overlay?.hide() },
            now: composition.now
        )
    }

    private func start(composition: Composition, board: Board, meetings: MeetingsWiring, settings: AppSettings) {
        let hub = hub
        Task {
            await composition.prepare()
            hub.report()
            if Self.needsSetupOnFirstLaunch() { open(.settings) }
            board.start()
            meetings.start()
            Watch.changes(of: { settings.shownCalendarIDs }, perform: { _ in board.schedule.reload() })
            dayObserver = NotificationCenter.default.addObserver(forName: .NSCalendarDayChanged, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated {
                    board.today.reload()
                    board.schedule.reload()
                }
            }
            await meetings.recording.resumeInterrupted()
        }
    }

    private func installShell(registry: CommandRegistry, focus: FocusModel, overlay: OverlayController) {
        let openSettings: @MainActor () -> Void = { [weak self] in self?.open(.settings) }
        ShellCommands.register(
            in: registry,
            focus: focus,
            hide: { overlay.hide() },
            openSettings: openSettings,
            quit: { NSApp.terminate(nil) }
        )
        let menu = MainMenu(openSettings: openSettings)
        menu.install()
        self.menu = menu
    }

    private func watch(
        _ settings: AppSettings,
        model: SettingsModel,
        overlay: OverlayController,
        settingsWindow: SettingsWindowController
    ) {
        let hotKey = GlobalHotKey { overlay.toggle() }
        self.hotKey = hotKey
        Watch.changes(of: { settings.hotKey }, perform: { key in
            model.hotKeyProblem = Self.register(key, on: hotKey)
        })
        Watch.changes(of: { settings.appearance }, perform: { appearance in
            overlay.appearance = appearance.nsAppearance
            settingsWindow.appearance = appearance.nsAppearance
        })
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            guard let link = DeepLink(url: url) else {
                AppLog.app.error("Unknown link \(url.absoluteString, privacy: .public)")
                continue
            }
            if overlay == nil {
                pendingLinks.append(link)
            } else {
                open(link)
            }
        }
    }

    private func open(_ link: DeepLink) {
        switch link {
        case .show:
            overlay?.show()
        case .settings:
            overlay?.hide(restoringFocus: false)
            settingsWindow?.show()
        case let .meeting(id):
            overlay?.show()
            meetingsWiring?.panel.open(id)
        }
    }

    private static func register(_ key: HotKey, on hotKey: GlobalHotKey) -> String? {
        let previous = hotKey.current
        if hotKey.register(key) {
            AppLog.app.notice("Hotkey registered: \(key.label, privacy: .public)")
            return nil
        }
        AppLog.app.error("Hotkey \(key.label, privacy: .public) could not be registered")
        if let previous, previous != key, hotKey.register(previous) {
            return "\(key.label) is taken by another app or macOS. \(previous.label) still works."
        }
        return "\(key.label) is taken by another app or macOS. Pick another shortcut."
    }
}
