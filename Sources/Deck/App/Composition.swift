import DeckActivity
import DeckCalendar
import DeckCapture
import DeckCore
import DeckFixtures
import DeckMeetings
import DeckState
import DeckThings
import Foundation

struct Composition {
    var todos: any TodoProvider & TodoLibrary
    var calendar: any CalendarProvider
    var recorder: any Recorder
    var pipeline: any MeetingPipeline
    var paths: AppPaths
    var now: @Sendable () -> Date
    var prepare: @Sendable () async -> Void
    var activityLog = ActivityLog(folder: nil)
    var firstSequence = 0

    static func make(options: LaunchOptions) -> Composition {
        let paths = AppPaths.current
        if let scenario = options.fixtures {
            if BuildFlavor.isDevelopment {
                AppLog.app.notice("Using fixtures: \(scenario.rawValue, privacy: .public)")
                return fixtures(scenario, paths: paths)
            }
            AppLog.app.notice("Ignoring --fixtures in a release build")
        }
        if let unknown = options.unknownFixtures {
            AppLog.app.error("Unknown fixtures scenario \(unknown, privacy: .public)")
        }
        let calendar = EventKitCalendarProvider(selected: { AppSettings.storedShownCalendarIDs() })
        let meetings = paths.folder("Meetings")
        let pipeline = LocalMeetingPipeline(
            base: paths.dataFolder,
            apiKey: { Keychain.geminiKey() },
            userName: { AppSettings.storedUserName() },
            removeFillers: { AppSettings.storedRemoveFillers() }
        )
        let activityFolder = ActivityFolder.defaultURL(isDevelopment: BuildFlavor.isDevelopment)
        return Composition(
            todos: ThingsTodoProvider(authToken: { Keychain().read(.thingsAuthToken) }),
            calendar: calendar,
            recorder: CoreAudioRecorder(),
            pipeline: pipeline,
            paths: paths,
            now: { Date() },
            prepare: {
                Task { _ = await calendar.requestAccess() }
                recoverRecordings(in: meetings)
                Task { await pipeline.resumePending() }
            },
            activityLog: ActivityLog(folder: activityFolder),
            firstSequence: ActivityFolder.lastSequence(in: activityFolder) + 1
        )
    }

    private static func fixtures(_ scenario: FixtureScenario, paths: AppPaths) -> Composition {
        let world = FixtureWorld(scenario: scenario)
        let now = world.now
        return Composition(
            todos: world.todos,
            calendar: world.calendar,
            recorder: world.recorder,
            pipeline: world.pipeline,
            paths: paths,
            now: { now },
            prepare: {}
        )
    }

    private static func recoverRecordings(in meetings: URL) {
        let folders = (try? FileManager.default.contentsOfDirectory(at: meetings, includingPropertiesForKeys: nil)) ?? []
        let journals = folders.filter {
            FileManager.default.fileExists(atPath: $0.appending(path: "recording.json").path(percentEncoded: false))
        }
        for folder in journals {
            do {
                if let journal = try CoreAudioRecorder.recover(in: folder), journal.phase == .recovered {
                    AppLog.app.notice("Recovered a recording with \(journal.segments.count) segments")
                }
            } catch {
                AppLog.app.error("Couldn't recover a recording: \(String(describing: error), privacy: .public)")
            }
        }
    }
}
