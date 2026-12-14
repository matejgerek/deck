@preconcurrency import AVFoundation
import Foundation

struct DictationAudio {
    let engine: AVAudioEngine
    let locale: String
    let source: AVAudioFormat
    let target: AVAudioFormat

    func fits(_ locale: String) -> Bool {
        self.locale == locale && engine.inputNode.outputFormat(forBus: 0) == source
    }
}
