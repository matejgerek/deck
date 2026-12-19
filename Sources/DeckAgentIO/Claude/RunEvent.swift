import Foundation

enum RunEvent: Sendable {
    case promptFailed
    case output(Data)
    case outputClosed
    case diagnostics(Data)
    case exited(Int32)
    case tick
}
