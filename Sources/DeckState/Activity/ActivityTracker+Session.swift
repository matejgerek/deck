import DeckCore
import Foundation

extension ActivityTracker {
    public func overlayShown(via: String, source: ActivitySource, p properties: [String: ActivityValue] = [:]) {
        session = "ov_" + String(UInt32.random(in: .min ... .max), radix: 36)
        sessionStart = now()
        sessionActions = 0
        resetFocus()
        var properties = properties
        properties["via"] = .string(via)
        log("overlay.shown", .attention, origin: .user(source), p: properties)
    }

    public func overlayHidden(via: String, source: ActivitySource) {
        guard session != nil else { return }
        flushFocus()
        var properties: [String: ActivityValue] = ["via": .string(via), "action_count": .int(sessionActions)]
        if let sessionStart { properties["dwell_ms"] = .int(milliseconds(since: sessionStart)) }
        log("overlay.hidden", .attention, origin: ActivityOrigin.current ?? .user(source), p: properties)
        session = nil
        sessionStart = nil
        pending = nil
    }

    public func noteHealth(_ name: String, scope: String, state: String, reason: String?) {
        let key = scope + ":" + name
        let previous = healthStates.updateValue(state, forKey: key)
        guard previous != state, previous != nil || state != "ok" else { return }
        var properties: [String: ActivityValue] = ["scope": .string(scope), "name": .string(name), "state": .string(state)]
        if let reason { properties["reason"] = .string(reason) }
        log("health.changed", .system, p: properties)
    }

    func noteRefresh(_ provider: String, trigger: RefreshTrigger, started: Date, result: Result<some Any, any Error>) {
        let error: (any Error)? = if case let .failure(failure) = result { failure } else { nil }
        let elapsed = milliseconds(since: started)
        guard error != nil || elapsed > Self.slowRefresh else { return }
        var properties: [String: ActivityValue] = [
            "provider": .string(provider), "trigger": .string(trigger.rawValue), "duration_ms": .int(elapsed),
        ]
        if let error { properties["error"] = .string(ActivityError.code(error)) }
        log("health.refreshed", .system, outcome: error.map(ActivityError.outcome) ?? .ok, ms: elapsed, p: properties)
    }

    private static let slowRefresh = 1_000
}
