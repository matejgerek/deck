import AVFoundation
import Foundation

// Built on the microphone queue, then handed to the control queue; never used from two queues at once.
final class MicrophoneInput: @unchecked Sendable {
    private(set) var ring: SampleRing?
    private(set) var voiceProcessing = false
    private let engine = AVAudioEngine()
    private let wantsVoiceProcessing: Bool
    private let deaf: Bool

    init(voiceProcessing: Bool = true, deaf: Bool = false) {
        wantsVoiceProcessing = voiceProcessing
        self.deaf = deaf
    }

    var isRunning: Bool { engine.isRunning }

    func start() throws(CaptureError) {
        let clock = ContinuousClock()
        let input = engine.inputNode
        if wantsVoiceProcessing {
            let began = clock.now
            enableVoiceProcessing(on: input)
            let elapsed = CaptureSession.milliseconds(began.duration(to: clock.now))
            CaptureLog.logger.notice("Voice processing setup took \(elapsed) ms (enabled \(self.voiceProcessing))")
        }
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            throw .microphoneUnavailable("The default input has no usable format.")
        }
        let ring = SampleRing(sampleRate: format.sampleRate)
        self.ring = ring
        let deaf = deaf
        // Voice processing reports extra channels (9 on a MacBook mic); the processed voice is channel 0.
        let channelCount = voiceProcessing ? 1 : Int(format.channelCount)
        input.installTap(onBus: 0, bufferSize: 2048, format: format) { buffer, _ in
            guard !deaf, let channels = buffer.floatChannelData else { return }
            ring.write(planar: channels, frames: Int(buffer.frameLength), channels: channelCount)
        }
        engine.connect(input, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0
        engine.prepare()
        let began = clock.now
        do {
            try engine.start()
        } catch {
            stop()
            throw .microphoneUnavailable(error.localizedDescription)
        }
        let elapsed = CaptureSession.milliseconds(began.duration(to: clock.now))
        CaptureLog.logger.notice("Microphone engine started in \(elapsed) ms at \(format.sampleRate, privacy: .public) Hz")
    }

    private func enableVoiceProcessing(on input: AVAudioInputNode) {
        do {
            try input.setVoiceProcessingEnabled(true)
            input.voiceProcessingOtherAudioDuckingConfiguration = AVAudioVoiceProcessingOtherAudioDuckingConfiguration(
                enableAdvancedDucking: false,
                duckingLevel: .min
            )
            voiceProcessing = true
        } catch {
            CaptureLog.logger.error("Voice processing is unavailable: \(error.localizedDescription, privacy: .public)")
        }
    }

    func stop() {
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        if voiceProcessing { try? engine.inputNode.setVoiceProcessingEnabled(false) }
        voiceProcessing = false
    }
}
