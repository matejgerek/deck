import AVFoundation
import Foundation
import Speech

struct DictationSession {
    let engine: AVAudioEngine
    let analyzer: SpeechAnalyzer
    let input: AsyncStream<AnalyzerInput>.Continuation
    let partials: AsyncStream<String>.Continuation
    let transcript: Task<String, Never>

    func stopAudio() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        engine.prepare()
        input.finish()
    }

    func cancel() async {
        stopAudio()
        await analyzer.cancelAndFinishNow()
        transcript.cancel()
        partials.finish()
    }
}
