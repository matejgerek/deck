import DeckAgent
import DeckAgentIO
import DeckCore
import DeckMeetings
import DeckState
import Foundation

@MainActor
enum AgentWiring {
    static func live(_ parts: AgentParts, outside: AgentSocketServer?) -> AgentStore {
        let board = parts.board
        let kit = DeckAgentKit(
            board: AgentBoard(
                today: board.today,
                schedule: board.schedule,
                blocks: board.blocks,
                panel: parts.meetings.panel,
                recording: parts.meetings.recording,
                focus: parts.focus,
                actions: board.actions
            ),
            sources: parts.sources,
            activity: parts.activity,
            moves: parts.moves,
            now: parts.now
        )
        let recording = parts.meetings.recording
        let context = AgentContext(
            systemPrompt: kit.systemPrompt,
            screenText: { kit.screenText() },
            locale: parts.locale,
            isEnabled: parts.isEnabled,
            isRecording: { recording.isRecording },
            confirm: { await confirm($0, in: board.today) }
        )
        let runner = ClaudeRunner(executable: { ClaudeLocator.executable() })
        let endpoint = LoopbackServer()
        let server = kit.server
        endpoint.setHandler { run, body in
            runner.requestBegan(for: run)
            defer { runner.requestEnded(for: run) }
            return await server.handle(run: run, body: body)
        }
        outside?.setHandler(
            { connection, line in await server.handleOutside(connection: connection, body: line) },
            closed: { connection in await server.outsideClosed(connection) }
        )
        let dictation: any Dictation
        if let sentence = parts.scriptedSentence {
            dictation = DemoDictation(sentence: sentence)
        } else {
            let speech = SpeechDictation()
            if parts.isEnabled() {
                let locale = parts.locale()
                Task(priority: .utility) { await speech.prewarm(locale: locale) }
            }
            dictation = speech
        }
        let services = AgentServices(dictation: dictation, runner: runner, endpoint: endpoint)
        let agent = AgentStore(services: services, context: context, actions: board.actions, focus: parts.focus, activity: parts.activity)
        server.observer = AgentToolObserver(
            isLive: { [weak agent] in agent?.isLive($0) ?? false },
            began: { [weak agent] run, action, target in agent?.toolBegan(run: run, action: action, target: target) },
            ended: { [weak agent] in agent?.toolEnded(run: $0) }
        )
        return agent
    }

    static func demo(_ parts: AgentParts) -> AgentStore {
        let recording = parts.meetings.recording
        let board = parts.board
        let context = AgentContext(
            systemPrompt: "",
            screenText: { "" },
            locale: parts.locale,
            isEnabled: parts.isEnabled,
            isRecording: { recording.isRecording },
            confirm: { await confirm($0, in: board.today) }
        )
        return demoStore(board: board, context: context, focus: parts.focus, activity: parts.activity)
    }

    static func snapshot(board: Board, recording: RecordingStore, focus: FocusModel, activity: ActivityTracker) -> AgentStore {
        let context = AgentContext(
            systemPrompt: "",
            screenText: { "" },
            locale: { Locale(identifier: AppSettings.defaultVoiceLocale) },
            isEnabled: { true },
            isRecording: { recording.isRecording },
            confirm: { await confirm($0, in: board.today) }
        )
        return demoStore(board: board, context: context, focus: focus, activity: activity)
    }

    private static func confirm(_ target: ActivityTarget, in today: TodayStore) async -> ActivityTarget {
        guard target.type == .todo, let real = await today.confirmedID(of: TodoID(target.id)) else { return target }
        return .todo(real)
    }

    private static func demoStore(board: Board, context: AgentContext, focus: FocusModel, activity: ActivityTracker) -> AgentStore {
        let variant = DemoVariant.current
        let script = DemoScript(today: board.today, activity: activity, variant: variant)
        let services = AgentServices(
            dictation: DemoDictation(sentence: variant.sentence),
            runner: DemoRunner(script: script),
            endpoint: DemoEndpoint()
        )
        let agent = AgentStore(services: services, context: context, actions: board.actions, focus: focus, activity: activity)
        script.agent = agent
        return agent
    }
}
