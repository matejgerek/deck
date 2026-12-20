import AppKit
import DeckActivity
import DeckAgent
import DeckAgentIO
import DeckCore
import DeckMeetings
import DeckState

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let options: LaunchOptions
    var overlay: OverlayController?
    private var settingsWindow: SettingsWindowController?
    private var hotKey: GlobalHotKey?
    private var menu: MainMenu?
    private let hub = HubStatus()
    private var pendingLinks: [DeepLink] = []
    private var meetingsWiring: MeetingsWiring?
    private var pill: PillController?
    private var today: TodayStore?
    private var dayObserver: (any NSObjectProtocol)?
    var activity: ActivityTracker?
    var activityLog: ActivityLog?
    var agent: AgentStore?
    var agentKeys: AgentKeyMonitor?
    var agentPill: AgentPillController?
    var outsideSocket: AgentSocketServer?

    init(options: LaunchOptions) {
        self.options = options
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard !Self.quitIfAnotherCopyIsRunning() else { return }
        let composition = Composition.make(options: options)
        let focus = FocusModel()
        let (activity, moves) = makeActivity(composition: composition, focus: focus)
        let settings = AppSettings(activity: activity)
        let registry = CommandRegistry(focus: focus, activity: activity)
        let board = Board(
            todos: composition.todos,
            calendar: composition.calendar,
            focus: focus,
            registry: registry,
            activity: activity,
            opener: LinkOpener { [weak self] url in
                // Get out of the way so the app that opens the link comes to the front.
                self?.overlay?.hide(via: "link_open", restoringFocus: false)
                NSWorkspace.shared.open(url)
            },
            placeRecents: .defaults,
            now: composition.now
        )
        today = board.today
        board.today.areas = settings.shownAreaIDs
        board.today.showsNoArea = settings.showsNoArea
        board.today.copyContext = { [weak self] todo in
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(TodoContext.text(for: todo), forType: .string)
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(600))
                self?.overlay?.hide(via: "copy_leave")
            }
        }
        let meetings = makeMeetings(composition: composition, board: board, focus: focus, registry: registry, activity: activity)
        meetingsWiring = meetings
        let agent = makeAgent(agentParts(composition, board, meetings, settings, (focus, activity, moves)), registry)
        let overlay = OverlayController(
            focus: focus,
            registry: registry,
            activity: activity,
            content: OverlayContent.make(registry: registry, focus: focus, board: board, meetings: meetings, now: composition.now,
                                         agent: agent)
        )
        overlay.context = { Self.overlayContext(board: board, meetings: meetings) }
        let model = Self.settingsModel(composition: composition, settings: settings, activity: activity)
        let hub = hub
        let settingsWindow = SettingsWindowController(model: model, activity: activity) { hub.report() }
        self.overlay = overlay
        pill = PillController(recording: meetings.recording, triggers: meetings.triggers, focus: focus, settings: settings)
        overlay.onDeckLink = { [weak self] link in self?.open(link) }
        overlay.onShow = { Self.reloadTodayIfUnavailable(board) }
        self.settingsWindow = settingsWindow

        installShell(registry: registry, overlay: overlay)

        watch(settings, model: model, overlay: overlay, settingsWindow: settingsWindow)

        LoginItem().applyDefaultOnce()
        hub.start()
        start(composition: composition, board: board, meetings: meetings, settings: settings)
        if options.fixtures != nil, BuildFlavor.isDevelopment {
            overlay.show(via: "launch", source: .auto)
        }
        let links = pendingLinks
        pendingLinks = []
        links.forEach(open)
    }

    func applicationWillTerminate(_ notification: Notification) {
        agent?.stop()
        ClaudeRunner.terminateAll()
        if outsideSocket?.stopBlocking(timeout: 0.5) == false {
            AppLog.app.error("The agent socket didn't close before quitting")
        }
        if today?.flushGraceBlocking(timeout: 5) == false {
            AppLog.app.error("Completed to-dos didn't finish saving before quitting")
        }
        if activityLog?.flushBlocking(timeout: 0.5) == false {
            AppLog.app.error("The activity log didn't finish writing before quitting")
        }
    }

    private func makeMeetings(
        composition: Composition,
        board: Board,
        focus: FocusModel,
        registry: CommandRegistry,
        activity: ActivityTracker
    ) -> MeetingsWiring {
        MeetingsWiring(
            recorder: composition.recorder,
            pipeline: composition.pipeline,
            todos: composition.todos,
            board: board,
            focus: focus,
            registry: registry,
            activity: activity,
            copier: TextCopier { text in
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(text, forType: .string)
            },
            leave: { [weak self] in self?.overlay?.hide(via: "copy_leave") },
            now: composition.now
        )
    }

    private func start(composition: Composition, board: Board, meetings: MeetingsWiring, settings: AppSettings) {
        let hub = hub
        let activity = activity
        Task {
            await composition.prepare()
            hub.report()
            let firstLaunch = Self.needsSetupOnFirstLaunch()
            if firstLaunch { openSettings(via: "first_launch", source: .auto) }
            board.start()
            meetings.start()
            Watch.changes(of: { settings.shownCalendarIDs }, perform: { _ in board.schedule.reload(.change) })
            Watch.changes(of: { settings.shownAreaIDs }, perform: { board.today.areas = $0 })
            Watch.changes(of: { settings.showsNoArea }, perform: { board.today.showsNoArea = $0 })
            dayObserver = NotificationCenter.default.addObserver(forName: .NSCalendarDayChanged, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated {
                    activity?.log("app.day_started", .system)
                    board.today.reload(.day)
                    board.schedule.reload(.day)
                }
            }
            let recovered = await meetings.recording.resumeInterrupted()
            await Self.logLaunch(activity, firstLaunch: firstLaunch, recovered: recovered)
        }
    }

    private func installShell(registry: CommandRegistry, overlay: OverlayController) {
        ShellCommands.register(
            in: registry,
            hide: { overlay.hide(via: "esc") },
            openSettings: { [weak self] in self?.openSettings(via: "shortcut", source: ActivityOrigin.current?.source ?? .key) },
            quit: { NSApp.terminate(nil) }
        )
        let menu = MainMenu { [weak self] in self?.openSettings(via: "menu", source: .click) }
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
            overlay?.show(via: "deeplink", source: .deeplink)
        case .settings:
            openSettings(via: "deeplink", source: .deeplink)
        case let .meeting(id):
            overlay?.show(via: "deeplink", source: .deeplink)
            ActivityOrigin.$current.withValue(.user(.deeplink)) {
                meetingsWiring?.panel.open(id, via: .deeplink)
            }
        }
    }

    private func openSettings(via: String, source: ActivitySource) {
        overlay?.hide(via: "settings", source: source, restoringFocus: false)
        settingsWindow?.show(via: via, source: source)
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
