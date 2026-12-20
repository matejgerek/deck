import DeckCore
import Foundation

final class CaptureMixer: @unchecked Sendable {
    private static let silenceLimit = Duration.seconds(20)
    private static let deviceChangeNotice = Duration.seconds(8)
    private static let lowDiskBytes: Int64 = 1_000_000_000

    private let queue = DispatchQueue(label: "com.matejgerek.deck.capture.writer", qos: .userInitiated)
    private let writer: SegmentWriter
    private let status: Broadcaster<RecordingStatus>
    private let clock = ContinuousClock()
    private let startedAt: ContinuousClock.Instant
    private let microphone: TrackBuffer
    private let system: TrackBuffer
    private let left: UnsafeMutablePointer<Float>
    private let right: UnsafeMutablePointer<Float>
    private var timer: DispatchSourceTimer?
    private var writtenFrames = 0
    private var ticks = 0
    private var lowDisk = false
    private var inputChangedAt: ContinuousClock.Instant?
    private var writeFailure: CaptureError?
    private var unavailable = Set<RecordingWarning>()
    private var conversation = ConversationDetector()

    init(folder: URL, status: Broadcaster<RecordingStatus>) throws(CaptureError) {
        writer = try SegmentWriter(folder: folder, startedAt: Date())
        self.status = status
        startedAt = clock.now
        let previous = writer.journal.tracks ?? []
        microphone = TrackBuffer(channel: "mic", now: startedAt, previous: previous.first { $0.channel == "mic" })
        system = TrackBuffer(channel: "system", now: startedAt, previous: previous.first { $0.channel == "system" })
        left = .allocate(capacity: SegmentWriter.chunkFrames)
        right = .allocate(capacity: SegmentWriter.chunkFrames)
    }

    deinit {
        left.deallocate()
        right.deallocate()
    }

    func begin() {
        queue.async { [self] in
            let timer = DispatchSource.makeTimerSource(queue: queue)
            let interval = DispatchTimeInterval.milliseconds(Int(VoiceActivity.tick * 1_000))
            timer.schedule(deadline: .now() + interval, repeating: interval, leeway: .milliseconds(10))
            timer.setEventHandler { [weak self] in self?.tick(final: false) }
            timer.resume()
            self.timer = timer
        }
    }

    func attach(_ source: CaptureSource, ring: SampleRing) {
        queue.async { [self] in track(source).attach(ring) }
    }

    func detach(_ source: CaptureSource) {
        queue.sync { track(source).detach() }
    }

    func setRate(_ rate: Double, of source: CaptureSource) {
        queue.async { [self] in track(source).setRate(rate) }
    }

    func noteUnavailable(_ source: CaptureSource) {
        queue.async { [self] in
            unavailable.insert(source == .microphone ? .microphoneUnavailable : .systemAudioUnavailable)
        }
    }

    func noteInputDeviceChanged() {
        queue.async { [self] in inputChangedAt = clock.now }
    }

    func finish() throws(CaptureError) -> CaptureSummary {
        let result: Result<CaptureSummary, CaptureError> = queue.sync {
            timer?.cancel()
            timer = nil
            tick(final: true)
            writer.record(tracks: [microphone.diagnostics, system.diagnostics])
            status.yield(.idle)
            return Result { () throws(CaptureError) -> CaptureSummary in
                if writeFailure == nil {
                    try writer.finish()
                } else {
                    try writer.finishAfterFailure()
                }
                return CaptureSummary(journal: writer.journal, systemHeardSound: system.heardSound, writeFailure: writeFailure)
            }
        }
        return try result.get()
    }

    private func track(_ source: CaptureSource) -> TrackBuffer {
        source == .microphone ? microphone : system
    }

    private func tick(final: Bool) {
        let now = clock.now
        let time = seconds(startedAt.duration(to: now))
        let micRMS = microphone.pull(at: time)
        let systemRMS = system.pull(at: time)
        microphone.meter(rms: micRMS, now: now)
        system.meter(rms: systemRMS, now: now)
        conversation.observe(microphone: micRMS, system: systemRMS)
        var pending = final
            ? max(microphone.backlog, system.backlog)
            : Int(time * SegmentWriter.sampleRate) - writtenFrames
        let maxTickFrames = Int(SegmentWriter.sampleRate * 5)
        if !final, pending > maxTickFrames {
            writtenFrames += pending - maxTickFrames
            pending = maxTickFrames
        }
        writer.record(tracks: [microphone.diagnostics, system.diagnostics])
        while pending > 0, writeFailure == nil {
            let count = min(pending, SegmentWriter.chunkFrames)
            microphone.render(into: left, count: count, flush: final)
            system.render(into: right, count: count, flush: final)
            do {
                try writer.append(left: left, right: right, count: count)
            } catch {
                writeFailure = error
                CaptureLog.logger.error("Writing the recording failed: \(error.description, privacy: .public)")
            }
            writtenFrames += count
            pending -= count
        }
        if ticks % 50 == 0 && writeFailure == nil { lowDisk = diskIsLow() }
        ticks += 1
        if !final { status.yield(currentStatus(now: now)) }
    }

    private func currentStatus(now: ContinuousClock.Instant) -> RecordingStatus {
        var warnings = unavailable
        if writeFailure != nil { warnings.insert(.writeFailed) }
        if microphone.lastSound.duration(to: now) > Self.silenceLimit { warnings.insert(.micSilent) }
        if system.lastSound.duration(to: now) > Self.silenceLimit { warnings.insert(.systemAudioSilent) }
        if let inputChangedAt, inputChangedAt.duration(to: now) < Self.deviceChangeNotice { warnings.insert(.inputDeviceChanged) }
        if lowDisk { warnings.insert(.lowDiskSpace) }
        return RecordingStatus(
            isRecording: true,
            elapsed: startedAt.duration(to: now),
            micLevel: microphone.level,
            systemLevel: system.level,
            warnings: warnings,
            inConversation: conversation.inConversation
        )
    }

    private func diskIsLow() -> Bool {
        let values = try? writer.folder.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        guard let available = values?.volumeAvailableCapacityForImportantUsage else { return false }
        return available < Self.lowDiskBytes
    }

    private func seconds(_ duration: Duration) -> Double {
        Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
    }
}
