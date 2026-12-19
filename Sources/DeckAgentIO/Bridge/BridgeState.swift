import Foundation

struct BridgeState {
    var socket: Int32 = -1
    var initialize: Data?
    var hasConnected = false
    var replayPending = false
    var awaited = 0
    var lastLaunch: ContinuousClock.Instant?

    mutating func drop(_ dropped: Int32) -> Bool {
        guard socket == dropped else { return false }
        socket = -1
        awaited = 0
        replayPending = false
        return true
    }
}
