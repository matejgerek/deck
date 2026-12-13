import DeckCore
import Foundation

public struct FixtureWorld: Sendable {
    public let scenario: FixtureScenario
    public let now: Date
    public let todos: FixtureTodoProvider
    public let calendar: FixtureCalendarProvider
    public let recorder: FixtureRecorder
    public let pipeline: FixtureMeetingPipeline

    public init(scenario: FixtureScenario, today: Date = Date(), calendar: Calendar = .current) {
        let day = FixtureDay(today, calendar: calendar)
        let failure = scenario.failure
        self.scenario = scenario
        self.now = day.at(scenario.clock.hour, scenario.clock.minute)
        self.todos = FixtureTodoProvider(
            content: FixtureTodos.make(scenario, on: day),
            day: day.day,
            calendar: calendar,
            failure: failure
        )
        self.calendar = FixtureCalendarProvider(
            events: FixtureEvents.make(scenario, on: day),
            calendars: scenario == .empty ? [] : FixtureCalendars.all,
            failure: failure
        )
        self.recorder = FixtureRecorder(failure: failure)
        self.pipeline = FixtureMeetingPipeline(details: FixtureMeetings.make(scenario, on: day), failure: failure)
    }
}
