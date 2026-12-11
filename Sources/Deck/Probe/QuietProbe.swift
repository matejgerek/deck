import DeckCapture
import DeckState
import Foundation

enum QuietProbe {
    static func run(_ arguments: [String]) -> Int32 {
        guard let path = arguments.first, !path.hasPrefix("--") else {
            let usage = "Usage: --probe quiet <meetingFolder> [--audio <dir>]... [--journal <recording.json>]\n"
            FileHandle.standardError.write(Data(usage.utf8))
            return 2
        }
        let folder = URL(fileURLWithPath: path)
        let journal = value(after: "--journal", in: arguments).map(URL.init(fileURLWithPath:))
            ?? folder.appending(path: "recording.json")
        let audioFolders = arguments.indices
            .filter { arguments[$0] == "--audio" && arguments.indices.contains($0 + 1) }
            .map { URL(fileURLWithPath: arguments[$0 + 1]) }
        do {
            let replay = try ConversationReplay(folder: folder, journal: journal, audioFolders: audioFolders)
            emit(report(for: replay))
            return 0
        } catch {
            FileHandle.standardError.write(Data("\(error.description)\n".utf8))
            return 1
        }
    }

    private static func report(for replay: ConversationReplay) -> QuietProbeReport {
        let timing = RecordingTriggerTiming.standard
        let tick = ConversationReplay.tick
        var report = QuietProbeReport(
            totalMinutes: minutes(Double(replay.inConversation.count) * tick),
            segmentsRead: replay.segmentsRead,
            segmentsMissing: replay.segmentsMissing
        )
        var tracker = QuietTracker(timing: timing)
        var deadline: Date?
        for (index, inConversation) in replay.inConversation.enumerated() {
            let offset = Double(index) * tick
            let moment = replay.startedAt.addingTimeInterval(offset)
            tracker.observe(inConversation: inConversation, at: moment)
            if report.armedMinute == nil, tracker.armedAt != nil { report.armedMinute = minutes(offset) }
            report.longestQuietSeconds = max(report.longestQuietSeconds, (tracker.quiet(at: moment) * 10).rounded() / 10)
            if inConversation { deadline = nil }
            if let deadline {
                if moment >= deadline {
                    report.stopMinute = minutes(offset)
                    break
                }
            } else if tracker.isDue(at: moment) {
                deadline = moment.addingTimeInterval(TimeInterval(timing.countdown.components.seconds))
                report.countdownMinutes.append(minutes(offset))
            }
        }
        return report
    }

    private static func minutes(_ seconds: Double) -> Double {
        (seconds / 6).rounded() / 10
    }

    private static func value(after flag: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }

    private static func emit(_ report: QuietProbeReport) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        guard let data = try? encoder.encode(report) else { return }
        FileHandle.standardOutput.write(data + Data("\n".utf8))
    }
}
