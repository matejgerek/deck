import Foundation

struct RunClock {
    var lastActivity: ContinuousClock.Instant = .now
    var requestsInFlight = 0

    var idle: Duration {
        requestsInFlight > 0 ? .zero : lastActivity.duration(to: .now)
    }
}
