import DeckCore
import DeckState
import Foundation

@MainActor
enum AgentWiring {
    static func make(
        demo: Bool,
        board: Board,
        recording: RecordingStore,
        settings: AppSettings,
        focus: FocusModel,
        activity: ActivityTracker
    ) -> AgentStore {
        let context = AgentContext(
            systemPrompt: "",
            screenText: { "" },
            locale: { Locale(identifier: settings.voiceLocale) },
            isEnabled: { settings.voiceCommands },
            isRecording: { recording.isRecording },
            confirm: { await confirm($0, in: board.today) }
        )
        return store(demo: demo, board: board, context: context, focus: focus, activity: activity)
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
        return store(demo: true, board: board, context: context, focus: focus, activity: activity)
    }

    private static func confirm(_ target: ActivityTarget, in today: TodayStore) async -> ActivityTarget {
        guard target.type == .todo, let real = await today.confirmedID(of: TodoID(target.id)) else { return target }
        return .todo(real)
    }

    private static func store(
        demo: Bool,
        board: Board,
        context: AgentContext,
        focus: FocusModel,
        activity: ActivityTracker
    ) -> AgentStore {
        guard demo else {
            let services = AgentServices(dictation: InertDictation(), runner: InertRunner(), endpoint: InertEndpoint())
            return AgentStore(services: services, context: context, actions: board.actions, focus: focus, activity: activity)
        }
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
