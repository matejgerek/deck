import AVFoundation
import DeckCore
import Foundation

public enum CaptureProbe {
    public static func run(_ arguments: [String]) async -> Int32 {
        if arguments.contains("--stress") { return await CaptureStressProbe.run(arguments) }
        if let path = value(after: "--recover", in: arguments) { return recover(URL(fileURLWithPath: path)) }
        let seconds = min(max(value(after: "--seconds", in: arguments).flatMap { Int($0) } ?? 10, 1), 600)
        let hardTimeout = max(30, seconds + 20)
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("deck-capture-probe-\(UUID().uuidString)")
        let recorder = CoreAudioRecorder()
        let finished = await ProbeDeadline.run(seconds: hardTimeout) {
            await probe(recorder: recorder, folder: folder, seconds: seconds)
        }
        var report: CaptureProbeReport
        if let finished {
            report = finished
        } else {
            report = CaptureProbeReport(health: await recorder.health, microphoneAuthorization: CapturePermissions.microphoneAuthorization)
            report.errors.append(CaptureError.timedOut("The capture probe").description)
        }
        try? FileManager.default.removeItem(at: folder)
        emit(report)
        return report.errors.isEmpty && report.segments > 0 ? 0 : 1
    }

    private static func probe(recorder: CoreAudioRecorder, folder: URL, seconds: Int) async -> CaptureProbeReport {
        var report = CaptureProbeReport(health: await recorder.health, microphoneAuthorization: CapturePermissions.microphoneAuthorization)
        let activity = Task { () -> Bool? in
            for await active in recorder.micActivity { return active }
            return nil
        }
        report.micInUseByOtherApp = await activity.value
        let collector = Task { () -> LevelStats in
            var stats = LevelStats()
            for await status in recorder.status { stats.add(status) }
            return stats
        }
        do {
            try await recorder.start(into: folder)
            try? await Task.sleep(for: .seconds(seconds))
            let journal = try await recorder.stopRecording().journal
            report.journalPhase = journal.phase.rawValue
            report.tracks = journal.tracks ?? []
            for segment in journal.segments {
                let url = folder.appendingPathComponent(segment.file)
                report.durations.append(RecordingRecovery.playableDuration(of: url) ?? 0)
                report.channelPeaks.append(peaks(of: url))
            }
            report.segments = journal.segments.count
        } catch {
            report.errors.append(String(describing: error))
        }
        collector.cancel()
        let stats = await collector.value
        report.statusUpdates = stats.count
        report.micLevel = ["max": rounded(stats.micMax), "avg": rounded(stats.micAverage)]
        report.systemLevel = ["max": rounded(stats.systemMax), "avg": rounded(stats.systemAverage)]
        report.warnings = stats.warnings.map(\.rawValue).sorted()
        report.sources = await recorder.lastSources
        report.errors += await recorder.lastProblems.map(\.description)
        report.health = await recorder.health
        return report
    }

    private static func recover(_ folder: URL) -> Int32 {
        do {
            guard let journal = try CoreAudioRecorder.recover(in: folder) else {
                FileHandle.standardError.write(Data("No recording journal in \(folder.path)\n".utf8))
                return 1
            }
            emit(journal)
            return 0
        } catch {
            FileHandle.standardError.write(Data("\(error)\n".utf8))
            return 1
        }
    }

    static func value(after flag: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }

    private static func peaks(of url: URL) -> [String: Double] {
        guard
            let file = try? AVAudioFile(forReading: url),
            let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
            (try? file.read(into: buffer)) != nil,
            let channels = buffer.floatChannelData
        else { return [:] }
        let names = ["mic", "system"]
        var result: [String: Double] = [:]
        for channel in 0..<min(Int(buffer.format.channelCount), names.count) {
            var peak: Float = 0
            for frame in 0..<Int(buffer.frameLength) { peak = max(peak, abs(channels[channel][frame])) }
            result[names[channel]] = rounded(Double(peak))
        }
        return result
    }

    private static func rounded(_ value: Double) -> Double {
        (value * 10_000).rounded() / 10_000
    }

    static func emit(_ value: some Encodable) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(value) else { return }
        FileHandle.standardOutput.write(data + Data("\n".utf8))
    }
}
