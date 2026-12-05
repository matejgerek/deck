import Foundation

public enum PermissionKind: String, CaseIterable, Sendable, Identifiable {
    case thingsData = "things-data"
    case automation
    case calendars
    case microphone
    case audioCapture = "audio-capture"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .thingsData: "Things data"
        case .automation: "Things automation"
        case .calendars: "Calendars"
        case .microphone: "Microphone"
        case .audioCapture: "System audio recording"
        }
    }

    public var purpose: String {
        switch self {
        case .thingsData: "Reads your Today list"
        case .automation: "Moves to-dos to the Trash"
        case .calendars: "Shows and edits your schedule"
        case .microphone: "Records your side of a meeting"
        case .audioCapture: "Records the other side of a call"
        }
    }

    public var canRequest: Bool {
        switch self {
        case .automation, .calendars, .microphone: true
        case .thingsData, .audioCapture: false
        }
    }

    public var settingsURL: URL? {
        let anchor = switch self {
        case .thingsData: "Privacy_AllFiles"
        case .calendars: "Privacy_Calendars"
        case .automation: "Privacy_Automation"
        case .microphone: "Privacy_Microphone"
        case .audioCapture: "Privacy_AudioCapture"
        }
        return URL(string: "x-apple.systempreferences:com.apple.preference.security?\(anchor)")
    }
}
