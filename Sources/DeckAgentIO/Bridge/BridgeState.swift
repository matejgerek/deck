import Foundation

struct BridgeState {
    var socket: Int32 = -1
    var initialize: Data?
    var hasConnected = false
    var replayPending = false
    var awaited = 0
    var lastLaunch: ContinuousClock.Instant?
}
