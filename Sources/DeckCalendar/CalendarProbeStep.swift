import Foundation

struct CalendarProbeStep: Encodable {
    var name: String
    var ok: Bool
    var ms: Double
    var detail: String?
    var error: String?

    static func measure(_ name: String, _ body: () async throws -> String?) async -> CalendarProbeStep {
        let clock = ContinuousClock()
        let started = clock.now
        do {
            let detail = try await body()
            return CalendarProbeStep(name: name, ok: true, ms: milliseconds(clock.now - started), detail: detail)
        } catch {
            return CalendarProbeStep(name: name, ok: false, ms: milliseconds(clock.now - started), error: String(describing: error))
        }
    }

    private static func milliseconds(_ duration: Duration) -> Double {
        let (seconds, attoseconds) = duration.components
        let value = Double(seconds) * 1_000 + Double(attoseconds) / 1e15
        return (value * 10).rounded() / 10
    }
}
