import DeckCore
import DeckState
import Foundation

@MainActor
struct MeetingsWiring {
    let recording: RecordingStore
    let meetings: MeetingsStore
    let panel: MeetingPanelStore
    let palette: PaletteStore
    let triggers: RecordingTriggers
    let joiner: MeetingJoiner
    private let commands: MeetingsCommandSet

    init(
        recorder: any Recorder,
        pipeline: any MeetingPipeline,
        todos: any TodoProvider,
        board: Board,
        focus: FocusModel,
        registry: CommandRegistry,
        activity: ActivityTracker = ActivityTracker(),
        copier: TextCopier = .none,
        leave: @escaping @MainActor () -> Void = {},
        now: @escaping @Sendable () -> Date
    ) {
        let addTodo: @Sendable (TodoDraft) async throws -> TodoID = { try await todos.create($0) }
        let schedule = board.schedule
        let today = board.today
        recording = RecordingStore(
            recorder: recorder,
            pipeline: pipeline,
            focus: focus,
            currentMeeting: { Self.currentMeeting(in: schedule) },
            now: now,
            activity: activity
        )
        meetings = MeetingsStore(
            pipeline: pipeline, focus: focus, addTodo: addTodo, now: now, actions: board.actions,
            removeTodo: { try await todos.apply(.trash, to: $0) }, activity: activity
        )
        panel = MeetingPanelStore(
            meetings: meetings,
            pipeline: pipeline,
            focus: focus,
            actions: board.actions,
            copier: copier,
            leave: leave,
            activity: activity
        )
        let panel = panel
        today.meetingOpener = { panel.open($0, via: .todoLink) }
        palette = PaletteStore(
            registry: registry,
            focus: focus,
            pipeline: pipeline,
            panel: panel,
            todos: {
                guard let list = today.currentList else { return [] }
                return (list.today + list.evening + list.done).map(\.todo)
            },
            addTodo: { today.capture($0, place: $1) },
            selectTodo: { id in
                today.select(id)
                focus.area = .today
            },
            activity: activity
        )
        triggers = RecordingTriggers(
            schedule: schedule, recording: recording, focus: focus, micActivity: recorder.micActivity, now: now, activity: activity
        )
        commands = MeetingsCommandSet(registry: registry, meetings: meetings, panel: panel, recording: recording, palette: palette)
        commands.install()
        palette.places = board.places
        meetings.attachPlaces(board.places, panel: panel, in: registry)
        let meetings = meetings
        focus.setSelectable(.meetings) { !meetings.rows.isEmpty }
        joiner = MeetingJoiner(schedule: schedule, recording: recording, actions: board.actions)
        registry.register(joiner.commands)
        registry.register(triggers.commands() + [Self.refreshCommand(today: today, schedule: schedule, meetings: meetings)])
    }

    private static func currentMeeting(in schedule: ScheduleStore) -> CalendarEvent? {
        if case let .inMeeting(entry, _, _)? = schedule.nowStatus { return entry.event }
        return nil
    }

    private static func refreshCommand(today: TodayStore, schedule: ScheduleStore, meetings: MeetingsStore) -> Command {
        Command(
            id: CommandID("board.refresh"),
            title: "Refresh Today, Schedule and meetings",
            shortcut: KeyShortcut(.character("r"), modifiers: .command),
            logsRun: true
        ) {
            today.reload()
            schedule.reload()
            meetings.reload()
        }
    }

    func start() {
        recording.start()
        meetings.start()
        panel.start()
        triggers.start()
    }

    func review() {
        if let id = recording.readyMeeting ?? meetings.latest?.id {
            panel.open(id, via: .latest)
        }
    }
}
