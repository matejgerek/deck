import AVFoundation
import CoreAudio
import DeckCore
import Foundation
import Synchronization

final class CaptureSession: @unchecked Sendable {
    private let queue = DispatchQueue(label: "com.matejgerek.deck.capture.control", qos: .userInitiated)
    private let microphoneQueue = DispatchQueue(label: "com.matejgerek.deck.capture.microphone", qos: .userInitiated)
    private let status: Broadcaster<RecordingStatus>
    private let problemLog = Mutex<[CaptureError]>([])
    private let sourceStates = Mutex<[String: String]>([:])
    private var mixer: CaptureMixer?
    private var microphone: MicrophoneInput?
    private var microphoneGeneration = 0
    private var system: SystemAudioTap?
    private var listeners: [HALListener] = []
    private var rateListeners: [HALListener] = []
    private var reportedSystemRate: Double?
    private var rateCheckPending = false
    private var watchdog: DispatchSourceTimer?
    private var inputRebuildPending = false
    private var outputRebuildPending = false

    init(status: Broadcaster<RecordingStatus>) {
        self.status = status
    }

    var problems: [CaptureError] { problemLog.withLock { $0 } }
    var sources: [String: String] { sourceStates.withLock { $0 } }

    func start(into folder: URL) async throws(CaptureError) {
        try await perform { () throws(CaptureError) in try self.startOnQueue(folder: folder) }
    }

    func stop() async throws(CaptureError) -> CaptureSummary {
        try await perform { () throws(CaptureError) -> CaptureSummary in try self.stopOnQueue() }
    }

    private func perform<T: Sendable>(_ work: @escaping @Sendable () throws(CaptureError) -> T) async throws(CaptureError) -> T {
        let result: Result<T, CaptureError> = await withCheckedContinuation { continuation in
            queue.async {
                continuation.resume(returning: Result { () throws(CaptureError) -> T in try work() })
            }
        }
        return try result.get()
    }

    private func startOnQueue(folder: URL) throws(CaptureError) {
        let mixer = try CaptureMixer(folder: folder, status: status)
        self.mixer = mixer
        mixer.begin()
        let systemStarted = startSystem()
        let microphoneStarted = openMicrophoneWhenAllowed(waiting: !systemStarted)
        guard microphoneStarted || systemStarted else {
            _ = try? mixer.finish()
            self.mixer = nil
            throw .noSourceStarted
        }
        installListeners()
        startWatchdog()
        CaptureLog.logger.notice("Recording started (microphone \(microphoneStarted), system audio \(systemStarted))")
    }

    private func stopOnQueue() throws(CaptureError) -> CaptureSummary {
        guard let mixer else { throw .notRecording }
        watchdog?.cancel()
        watchdog = nil
        listeners = []
        rateListeners = []
        stopMicrophone()
        stopSystem()
        let summary = try mixer.finish()
        self.mixer = nil
        CaptureLog.logger.notice("Recording stopped with \(summary.journal.segments.count) segments")
        return summary
    }

    // AVAudioEngine.start() blocks until the microphone prompt is answered, so the prompt is requested
    // separately and the microphone joins the recording once access is granted.
    private func openMicrophoneWhenAllowed(waiting: Bool) -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            return startMicrophone(waiting: waiting)
        case .notDetermined:
            sourceStates.withLock { $0[CaptureSource.microphone.rawValue] = "awaitingPermission" }
            AVCaptureDevice.requestAccess(for: .audio) { [weak self] granted in
                guard let session = self else { return }
                session.queue.async { session.microphoneAccessAnswered(granted) }
            }
            return true
        default:
            record(.microphoneUnavailable("Microphone access is turned off for Deck."), source: .microphone)
            return false
        }
    }

    private func microphoneAccessAnswered(_ granted: Bool) {
        guard mixer != nil, microphone == nil else { return }
        if granted {
            _ = startMicrophone(waiting: false)
        } else {
            record(.microphoneUnavailable("Microphone access was declined."), source: .microphone)
        }
    }

    // Opening the microphone can block for many seconds (a Bluetooth headset switching to call mode), so it runs
    // off the control queue and joins the recording when ready, unless it is the only source.
    private func startMicrophone(waiting: Bool) -> Bool {
        microphoneGeneration += 1
        let generation = microphoneGeneration
        let bluetooth = HAL.isBluetooth(HAL.defaultInputDevice())
        sourceStates.withLock { $0[CaptureSource.microphone.rawValue] = "starting" }
        guard !waiting else {
            return adoptMicrophone(Self.openMicrophone(bluetooth: bluetooth), generation: generation)
        }
        microphoneQueue.async { [weak self] in
            let result = Self.openMicrophone(bluetooth: bluetooth)
            guard let session = self else {
                if case let .success(input) = result { input.stop() }
                return
            }
            session.queue.async { _ = session.adoptMicrophone(result, generation: generation) }
        }
        return true
    }

    private func adoptMicrophone(_ result: Result<MicrophoneInput, CaptureError>, generation: Int) -> Bool {
        let current = mixer != nil && generation == microphoneGeneration && microphone == nil
        switch result {
        case let .success(input):
            guard current else {
                input.stop()
                return false
            }
            microphone = input
            if let ring = input.ring { mixer?.attach(.microphone, ring: ring) }
            sourceStates.withLock { $0[CaptureSource.microphone.rawValue] = input.voiceProcessing ? "voiceProcessing" : "raw" }
            return true
        case let .failure(error):
            if current { record(error, source: .microphone) }
            return false
        }
    }

    private static func openMicrophone(bluetooth: Bool) -> Result<MicrophoneInput, CaptureError> {
        let clock = ContinuousClock()
        let began = clock.now
        if bluetooth {
            // A headset in call mode already cancels echo, and voice processing on it can stall for seconds.
            CaptureLog.logger.notice("The default input is Bluetooth; opening the microphone without voice processing")
        } else {
            let input = MicrophoneInput()
            do {
                try input.start()
                logOpened(input, after: began.duration(to: clock.now))
                return .success(input)
            } catch {
                // Voice processing can't start with some inputs (aggregate devices); plain input still works.
                let elapsed = milliseconds(began.duration(to: clock.now))
                CaptureLog.logger.error(
                    "Microphone with voice processing failed after \(elapsed) ms, trying without: \(error.description, privacy: .public)"
                )
            }
        }
        let input = MicrophoneInput(voiceProcessing: false)
        do {
            try input.start()
        } catch {
            return .failure(error)
        }
        logOpened(input, after: began.duration(to: clock.now))
        return .success(input)
    }

    private static func logOpened(_ input: MicrophoneInput, after elapsed: Duration) {
        let mode = input.voiceProcessing ? "voiceProcessing" : "raw"
        let total = milliseconds(elapsed)
        CaptureLog.logger.notice("Microphone opened (\(mode, privacy: .public)) in \(total) ms")
    }

    static func milliseconds(_ duration: Duration) -> Int {
        Int(duration / .milliseconds(1))
    }

    private func stopMicrophone() {
        microphoneGeneration += 1
        guard let microphone else { return }
        microphone.stop()
        mixer?.detach(.microphone)
        self.microphone = nil
    }

    private func startSystem() -> Bool {
        let tap = SystemAudioTap()
        do {
            try tap.start()
        } catch {
            record(error, source: .system)
            return false
        }
        system = tap
        if let ring = tap.ring { mixer?.attach(.system, ring: ring) }
        reportedSystemRate = tap.ring?.sampleRate
        rateListeners = tap.rateListeners(queue: queue) { [weak self] in self?.scheduleRateCheck() }
        sourceStates.withLock { $0[CaptureSource.system.rawValue] = "processTap" }
        return true
    }

    private func stopSystem() {
        guard let system else { return }
        rateListeners = []
        system.stop()
        mixer?.detach(.system)
        self.system = nil
    }

    private func record(_ error: CaptureError, source: CaptureSource) {
        CaptureLog.logger.error("\(source.rawValue, privacy: .public) failed: \(error.description, privacy: .public)")
        problemLog.withLock { $0.append(error) }
        sourceStates.withLock { $0[source.rawValue] = "failed" }
        mixer?.noteUnavailable(source)
    }

    private func installListeners() {
        let input = HALListener(object: HAL.system, selector: kAudioHardwarePropertyDefaultInputDevice, queue: queue) { [weak self] in
            self?.scheduleInputRebuild()
        }
        let output = HALListener(object: HAL.system, selector: kAudioHardwarePropertyDefaultOutputDevice, queue: queue) { [weak self] in
            self?.scheduleOutputRebuild()
        }
        listeners = [input, output].compactMap { $0 }
    }

    private func scheduleInputRebuild() {
        guard !inputRebuildPending else { return }
        inputRebuildPending = true
        queue.asyncAfter(deadline: .now() + 0.4) { [self] in
            inputRebuildPending = false
            guard mixer != nil else { return }
            CaptureLog.logger.notice("Default input changed; reopening the microphone")
            mixer?.noteInputDeviceChanged()
            stopMicrophone()
            _ = openMicrophoneWhenAllowed(waiting: false)
        }
    }

    private func scheduleOutputRebuild() {
        guard !outputRebuildPending else { return }
        outputRebuildPending = true
        queue.asyncAfter(deadline: .now() + 0.4) { [self] in
            outputRebuildPending = false
            guard mixer != nil else { return }
            CaptureLog.logger.notice("Default output changed; rebuilding the system audio tap")
            stopSystem()
            _ = startSystem()
        }
    }

    private func scheduleRateCheck() {
        guard !rateCheckPending else { return }
        rateCheckPending = true
        queue.asyncAfter(deadline: .now() + 0.3) { [self] in
            rateCheckPending = false
            guard mixer != nil, let rate = system?.currentRate(), rate != reportedSystemRate else { return }
            CaptureLog.logger.notice("System audio format changed to \(rate, privacy: .public) Hz")
            reportedSystemRate = rate
            mixer?.setRate(rate, of: .system)
        }
    }

    private func startWatchdog() {
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + .seconds(2), repeating: .seconds(2), leeway: .milliseconds(200))
        timer.setEventHandler { [weak self] in self?.checkSources() }
        timer.resume()
        watchdog = timer
    }

    private func checkSources() {
        guard mixer != nil else { return }
        if let microphone, !microphone.isRunning {
            CaptureLog.logger.notice("The microphone engine stopped; restarting it")
            stopMicrophone()
            _ = startMicrophone(waiting: false)
        }
        if let system, !system.isAlive {
            CaptureLog.logger.notice("The capture device died; rebuilding the system audio tap")
            stopSystem()
            _ = startSystem()
        }
    }
}
