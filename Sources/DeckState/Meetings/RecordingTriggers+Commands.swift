import Foundation

extension RecordingTriggers {
    public func commands() -> [Command] {
        [
            Command(
                id: CommandID("recording.ending.stop"),
                title: "Stop now",
                shortcut: KeyShortcut(.character("r")),
                layer: .recordingEnding,
                showsInHints: true,
                perform: { [weak self] in self?.stopNow() }
            ),
            Command(
                id: CommandID("recording.ending.keep"),
                title: "Keep recording",
                shortcut: KeyShortcut(.escape),
                layer: .recordingEnding,
                showsInHints: true,
                perform: { [weak self] in self?.keepRecording() }
            ),
        ]
    }
}
