import DeckCore
import Foundation

public struct AgentSources: Sendable {
    public var library: any TodoLibrary
    public var calendar: any CalendarProvider
    public var pipeline: any MeetingPipeline

    public init(library: any TodoLibrary, calendar: any CalendarProvider, pipeline: any MeetingPipeline) {
        self.library = library
        self.calendar = calendar
        self.pipeline = pipeline
    }
}
