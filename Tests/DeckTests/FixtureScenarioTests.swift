import DeckCore
import DeckFixtures
import Foundation
import Testing

struct FixtureScenarioTests {
    @Test func busyDayHasFourteenSuggestedTodos() async throws {
        let world = FixtureWorld(scenario: .busyDay)
        let pending = try await world.pipeline.meetings().map(\.pendingSuggestions).reduce(0, +)
        #expect(pending == 14)
    }

    @Test func quietDayKeepsTwoEvents() async throws {
        let world = FixtureWorld(scenario: .quietDay)
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: world.now)
        let events = try await world.calendar.events(in: DateInterval(start: start, duration: 86_400))
        #expect(events.map(\.title) == ["Draft Q1 roadmap", "Climbing"])
    }

    @Test func unavailableScenarioReportsAFix() async {
        let world = FixtureWorld(scenario: .unavailable)
        guard case let .unavailable(_, fix) = await world.todos.health else {
            Issue.record("expected unavailable")
            return
        }
        #expect(fix != nil)
    }
}
