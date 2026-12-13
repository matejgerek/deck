import Foundation

enum DemoVariant: String {
    case full
    case missing
    case stuck

    static var current: DemoVariant {
        ProcessInfo.processInfo.environment["DECK_AGENT_DEMO"].flatMap(DemoVariant.init(rawValue:)) ?? .full
    }

    var sentence: String {
        switch self {
        case .full, .stuck:
            "Add to-dos to send the revised quote to Kovac and confirm January pallet volumes. Oh, and move the invoice to Friday."
        case .missing:
            "Move the insurance to-do to tomorrow."
        }
    }
}
