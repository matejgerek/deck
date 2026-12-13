import Foundation

enum RunEvent: Sendable {
    case output(Data)
    case outputClosed
    case diagnostics(Data)
    case exited(Int32)
    case tick
}
