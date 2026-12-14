import Foundation

extension RecordingTriggers {
    public func commands() -> [Command] {
        [
            .key("recording.ending.stop", "Stop now", .character("r"), layer: .recordingEnding, hint: true) { [weak self] in
                self?.stopNow()
            },
            .key("recording.ending.keep", "Keep recording", .escape, layer: .recordingEnding, hint: true) { [weak self] in
                self?.keepRecording()
            },
        ]
    }
}
