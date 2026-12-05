import AVFoundation
import Foundation

final class MicrophoneInput {
    private(set) var ring: SampleRing?
    private(set) var voiceProcessing = false
    private let engine = AVAudioEngine()
    private let wantsVoiceProcessing: Bool

    init(voiceProcessing: Bool = true) {
        wantsVoiceProcessing = voiceProcessing
    }

    var isRunning: Bool { engine.isRunning }

    func start() throws(CaptureError) {
        let input = engine.inputNode
        if wantsVoiceProcessing {
            enableVoiceProcessing(on: input)
        }
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            throw .microphoneUnavailable("The default input has no usable format.")
        }
        let ring = SampleRing(sampleRate: format.sampleRate)
        self.ring = ring
        input.installTap(onBus: 0, bufferSize: 2048, format: format) { buffer, _ in
            guard let channels = buffer.floatChannelData else { return }
            ring.write(interleaved: channels[0], frames: Int(buffer.frameLength), channels: 1)
        }
        engine.connect(input, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0
        engine.prepare()
        do {
            try engine.start()
        } catch {
            stop()
            throw .microphoneUnavailable(error.localizedDescription)
        }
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
