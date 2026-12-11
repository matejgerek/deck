import DeckCalendar
import DeckCapture
import DeckMeetings
import DeckThings
import Foundation

enum Probe {
    static func run(_ kind: ProbeKind, arguments: [String]) async -> Int32 {
        switch kind {
        case .things: await ThingsProbe.run(arguments)
        case .calendar: await CalendarProbe.run(arguments)
        case .capture: await CaptureProbe.run(arguments)
        case .pipeline: await PipelineProbe.run(arguments) { Keychain.geminiKey() }
        case .shell: await ShellProbe.run(arguments)
        case .quiet: QuietProbe.run(arguments)
        }
    }
}
