import DeckAgent
import DeckState
import Foundation

@MainActor
struct AgentParts {
    let board: Board
    let meetings: MeetingsWiring
    let sources: AgentSources
    let focus: FocusModel
    let activity: ActivityTracker
    let moves: RecentMoves
    let now: @Sendable () -> Date
    var locale: @MainActor () -> Locale = { Locale(identifier: AppSettings.defaultVoiceLocale) }
    var isEnabled: @MainActor () -> Bool = { true }
    var outsideEnabled: @MainActor @Sendable () -> Bool = { false }
    var scriptedSentence: String?
}
