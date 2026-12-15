import Foundation

enum CaptureStressProbe {
    static func run(_ arguments: [String]) async -> Int32 {
        let count = min(max(CaptureProbe.value(after: "--stress", in: arguments).flatMap { Int($0) } ?? 10, 1), 100)
        let seconds = min(max(CaptureProbe.value(after: "--seconds", in: arguments).flatMap { Int($0) } ?? 20, 5), 120)
        let seed = CaptureProbe.value(after: "--seed", in: arguments).flatMap { UInt64($0) } ?? UInt64.random(in: 1...UInt64(UInt32.max))
        let fixedSettle = CaptureProbe.value(after: "--settle", in: arguments).flatMap { Double($0) }
        var random = ProbeRandom(seed: seed)
        var tuning = CaptureTuning.standard
        tuning.reopensSilentMicrophone = !arguments.contains("--without-reopen")
        let bound = Self.seconds(tuning.microphoneStallLimit + tuning.watchdogInterval * 2) + 1
        var report = CaptureStressReport(
            seed: seed,
            secondsPerIteration: seconds,
            silenceBoundSeconds: bound,
            reopensSilentMicrophone: tuning.reopensSilentMicrophone
        )
        for index in 1...count {
            let settle = fixedSettle ?? Self.settle(using: &random)
            tuning.settleAfterVoiceProcessingFailure = .milliseconds(Int(settle * 1_000))
            tuning.deafFirstMicrophone = Bool.random(using: &random)
            let iteration = await Self.record(index: index, tuning: tuning, seconds: seconds, bound: bound)
            report.iterations.append(iteration)
            let line = "\(index)/\(count) settle \(settle) s, deaf first microphone \(tuning.deafFirstMicrophone): "
                + "\(iteration.outcome), silent at most \(iteration.microphone.longestSilenceSeconds) s, "
                + "\(iteration.holds ? "holds" : "VIOLATED")\n"
            FileHandle.standardError.write(Data(line.utf8))
            try? await Task.sleep(for: .seconds(2))
        }
        report.violations = report.iterations.count { !$0.holds }
        CaptureProbe.emit(report)
        return report.violations == 0 ? 0 : 1
    }

    // Half the draws sit near the edge where the plain input stops failing, which is where an engine that runs
    // without ever delivering audio appears.
    private static func settle(using random: inout ProbeRandom) -> Double {
        let value = Bool.random(using: &random)
            ? Double.random(in: 0.3...0.6, using: &random)
            : Double.random(in: 0...1.5, using: &random)
        return (value * 1_000).rounded() / 1_000
    }

    private static func record(index: Int, tuning: CaptureTuning, seconds: Int, bound: Double) async -> CaptureStressIteration {
        let recorder = CoreAudioRecorder(tuning: tuning)
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("deck-capture-stress-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let failures: [String]? = await ProbeDeadline.run(seconds: seconds + 30) {
            do {
                try await recorder.start(into: folder)
                try? await Task.sleep(for: .seconds(seconds))
                try await recorder.stopRecording()
                return []
            } catch {
                return [String(describing: error)]
            }
        }
        var iteration = CaptureStressIteration(
            index: index,
            settleSeconds: Self.seconds(tuning.settleAfterVoiceProcessingFailure),
            deafFirstMicrophone: tuning.deafFirstMicrophone
        )
        iteration.sources = await recorder.lastSources
        iteration.microphone = await recorder.lastMicrophoneWatch
        iteration.errors = (failures ?? [CaptureError.timedOut("The recording").description])
            + (await recorder.lastProblems.map(\.description))
        let reported = iteration.sources[CaptureSource.microphone.rawValue] == "failed"
        iteration.outcome = failures == nil ? "timedOut"
            : iteration.microphone.deliveringAtEnd ? "delivering"
            : reported ? "reportedUnavailable"
            : "silent"
        iteration.holds = (iteration.outcome == "delivering" || iteration.outcome == "reportedUnavailable")
            && iteration.microphone.longestSilenceSeconds <= bound
        return iteration
    }

    private static func seconds(_ duration: Duration) -> Double {
        Double(CaptureSession.milliseconds(duration)) / 1_000
    }
}
