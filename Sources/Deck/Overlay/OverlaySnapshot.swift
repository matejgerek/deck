import AppKit
import DeckAgent
import DeckCore
import DeckFixtures
import DeckState
import DeckUI
import SwiftUI

@MainActor
enum OverlaySnapshot {
    static func render(_ scenario: FixtureScenario, to url: URL) async -> Int32 {
        let world = FixtureWorld(scenario: scenario)
        let now = world.now
        let focus = FocusModel()
        let registry = CommandRegistry(focus: focus)
        let board = Board(todos: world.todos, calendar: world.calendar, focus: focus, registry: registry, opener: Self.links, now: { now })
        await board.today.refresh()
        await board.schedule.refresh()
        await board.places.refresh()
        let meetings = MeetingsWiring(
            recorder: world.recorder,
            pipeline: world.pipeline,
            todos: world.todos,
            board: board,
            focus: focus,
            registry: registry,
            now: { now }
        )
        await meetings.meetings.refresh()
        let agent = makeAgent(world: world, board: board, meetings: meetings, focus: focus)
        agent.register(in: registry)
        ShellCommands.register(in: registry, hide: {}, openSettings: {}, quit: {})
        switch ProcessInfo.processInfo.environment["DECK_SNAPSHOT_OPEN"] {
        case "palette": meetings.palette.open()
        case "meeting": meetings.review()
        case "prompt":
            if case let .inMeeting(entry, _, _)? = board.schedule.nowStatus { meetings.recording.prompt(for: entry.event) }
        default: break
        }
        if let keys = ProcessInfo.processInfo.environment["DECK_SNAPSHOT_KEYS"] {
            await SnapshotKeys.play(
                keys,
                registry: registry,
                focus: focus,
                today: board.today,
                palette: meetings.palette,
                places: board.places,
                agent: agent,
                actions: board.actions
            )
        }
        let size = NSSize(width: 1440, height: 900)
        let isLight = ProcessInfo.processInfo.environment["DECK_APPEARANCE"] == "light"
        let desk = isLight
            ? Color(.sRGB, red: 0.788, green: 0.808, blue: 0.839)
            : Color(.sRGB, red: 0.106, green: 0.133, blue: 0.188)
        let content = OverlayContent.make(registry: registry, focus: focus, board: board, meetings: meetings, now: { now }, agent: agent)
        let view = NSHostingView(rootView: content
            .frame(width: size.width, height: size.height)
            .overlay(alignment: .top) { SnapshotAgentSteps.pill(agent) }
            .background(desk)
            .environment(\.colorScheme, isLight ? .light : .dark))
        view.frame = NSRect(origin: .zero, size: size)
        view.appearance = NSAppearance(named: isLight ? .aqua : .darkAqua)
        view.layoutSubtreeIfNeeded()
        try? await Task.sleep(for: .milliseconds(300))
        view.layoutSubtreeIfNeeded()
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return 1 }
        view.cacheDisplay(in: view.bounds, to: rep)
        guard let png = rep.representation(using: .png, properties: [:]), (try? png.write(to: url)) != nil else { return 1 }
        return 0
    }

    private static func makeAgent(world: FixtureWorld, board: Board, meetings: MeetingsWiring, focus: FocusModel) -> AgentStore {
        guard let sentence = ProcessInfo.processInfo.environment["DECK_AGENT_SAY"] else {
            return AgentWiring.snapshot(board: board, recording: meetings.recording, focus: focus, activity: ActivityTracker())
        }
        let now = world.now
        let moves = RecentMoves(log: NoActivity())
        return AgentWiring.live(AgentParts(
            board: board,
            meetings: meetings,
            sources: AgentSources(library: world.todos, calendar: world.calendar, pipeline: world.pipeline),
            focus: focus,
            activity: ActivityTracker(recorder: moves, focus: focus),
            moves: moves,
            now: { now },
            scriptedSentence: sentence
        ), outside: nil)
    }

    private static let links = LinkOpener { print("open \($0)") }
}
