import DeckCore
import Foundation

enum ThingsWriteAttempt: Sendable {
    case url(ThingsURLCommand)
    case script(ThingsAppleScript)

    var name: String {
        switch self {
        case let .url(command): "URL \(command.command)"
        case let .script(script): "AppleScript \(script.name)"
        }
    }

    var path: TodoWritePath {
        switch self {
        case .url: .url
        case .script: .appleScript
        }
    }
}
