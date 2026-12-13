import DeckCore
import Foundation

@MainActor
public struct AgentContext {
    public var systemPrompt: String
    public var screenText: @MainActor () -> String
    public var locale: @MainActor () -> Locale
    public var isEnabled: @MainActor () -> Bool
    public var isRecording: @MainActor () -> Bool
    public var confirm: @MainActor (ActivityTarget) async -> ActivityTarget

    public init(
        systemPrompt: String,
        screenText: @escaping @MainActor () -> String,
        locale: @escaping @MainActor () -> Locale,
        isEnabled: @escaping @MainActor () -> Bool,
        isRecording: @escaping @MainActor () -> Bool,
        confirm: @escaping @MainActor (ActivityTarget) async -> ActivityTarget = { $0 }
    ) {
        self.systemPrompt = systemPrompt
        self.screenText = screenText
        self.locale = locale
        self.isEnabled = isEnabled
        self.isRecording = isRecording
        self.confirm = confirm
    }
}
