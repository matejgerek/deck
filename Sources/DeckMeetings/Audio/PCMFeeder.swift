import AVFoundation

final class PCMFeeder: @unchecked Sendable {
    private let buffer: AVAudioPCMBuffer
    private var supplied = false

    init(buffer: AVAudioPCMBuffer) {
        self.buffer = buffer
    }

    func next(_ state: UnsafeMutablePointer<AVAudioConverterInputStatus>) -> AVAudioBuffer? {
        if supplied {
            state.pointee = .endOfStream
            return nil
        }
        supplied = true
        state.pointee = .haveData
        return buffer
    }
}
