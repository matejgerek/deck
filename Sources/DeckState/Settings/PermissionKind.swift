import Foundation

public enum PermissionKind: String, CaseIterable, Sendable, Identifiable {
    case calendars
    case automation
    case microphone
    case audioCapture = "audio-capture"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .calendars: "Calendars"
        case .automation: "Automation (Things)"
        case .microphone: "Microphone"
        case .audioCapture: "System audio recording"
        }
    }

    public var settingsURL: URL? {
        let anchor = switch self {
        case .calendars: "Privacy_Calendars"
        case .automation: "Privacy_Automation"
        case .microphone: "Privacy_Microphone"
        case .audioCapture: "Privacy_AudioCapture"
        }
        return URL(string: "x-apple.systempreferences:com.apple.preference.security?\(anchor)")
    }
}
