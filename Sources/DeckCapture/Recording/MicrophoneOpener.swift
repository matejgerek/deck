import CoreAudio
import Foundation
import Synchronization

final class MicrophoneOpener: Sendable {
    private let tuning: CaptureTuning
    private let voiceProcessingFailed = Mutex<Set<String>>([])
    private let deafPending: Mutex<Bool>

    init(tuning: CaptureTuning) {
        self.tuning = tuning
        deafPending = Mutex(tuning.deafFirstMicrophone)
    }

    func open() -> Result<MicrophoneInput, CaptureError> {
        let clock = ContinuousClock()
        let began = clock.now
        let device = HAL.defaultInputDevice()
        let deviceUID = HAL.string(device, kAudioDevicePropertyDeviceUID) ?? String(device)
        let deaf = deafPending.withLock { pending in
            defer { pending = false }
            return pending
        }
        if HAL.isBluetooth(device) {
            // A headset in call mode already cancels echo, and voice processing on it can stall for seconds.
            CaptureLog.logger.notice("The default input is Bluetooth; opening the microphone without voice processing")
        } else if voiceProcessingFailed.withLock({ $0.contains(deviceUID) }) {
            CaptureLog.logger.notice("Voice processing already failed on this input; opening the microphone without it")
        } else {
            let input = MicrophoneInput(deaf: deaf)
            do {
                try input.start()
                logOpened(input, after: began.duration(to: clock.now))
                return .success(input)
            } catch {
                voiceProcessingFailed.withLock { _ = $0.insert(deviceUID) }
                let elapsed = CaptureSession.milliseconds(began.duration(to: clock.now))
                CaptureLog.logger.error(
                    "Microphone with voice processing failed after \(elapsed) ms: \(error.description, privacy: .public)"
                )
                return openPlainAfterFailure(deaf: deaf, began: began)
            }
        }
        let input = MicrophoneInput(voiceProcessing: false, deaf: deaf)
        do {
            try input.start()
        } catch {
            return .failure(error)
        }
        logOpened(input, after: began.duration(to: clock.now))
        return .success(input)
    }

    // The failed start tears its devices down asynchronously; opening the plain input before that finishes
    // either fails or yields an engine that runs but never delivers audio.
    private func openPlainAfterFailure(deaf: Bool, began: ContinuousClock.Instant) -> Result<MicrophoneInput, CaptureError> {
        let settle = CaptureSession.milliseconds(tuning.settleAfterVoiceProcessingFailure)
        var failure = CaptureError.microphoneUnavailable("The plain input was not tried.")
        for attempt in 1...2 {
            CaptureLog.logger.notice("Opening the microphone without voice processing in \(settle) ms (attempt \(attempt))")
            Thread.sleep(forTimeInterval: Double(settle) / 1_000)
            let input = MicrophoneInput(voiceProcessing: false, deaf: deaf)
            do {
                try input.start()
                logOpened(input, after: began.duration(to: ContinuousClock.now))
                return .success(input)
            } catch {
                failure = error
            }
        }
        return .failure(failure)
    }

    private func logOpened(_ input: MicrophoneInput, after elapsed: Duration) {
        let mode = input.voiceProcessing ? "voiceProcessing" : "raw"
        let total = CaptureSession.milliseconds(elapsed)
        CaptureLog.logger.notice("Microphone opened (\(mode, privacy: .public)) in \(total) ms")
    }
}
