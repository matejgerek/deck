import DeckCore
import Foundation

extension MeetingPanelStore {
    public var speakerShares: [SpeakerShare] {
        detail?.transcript.map(SpeakerShare.shares) ?? []
    }

    public var isRenaming: Bool {
        detail != nil && renamingSpeaker != nil && focus.layer == .speakerRename
    }

    public var renameChoices: [String] {
        let typed = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
        let taken = Set(speakerShares.map(\.speaker.name))
        var seen = Set<String>()
        return (detail?.meeting.people ?? [])
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && !taken.contains($0) && seen.insert($0.lowercased()).inserted }
            .filter { typed.isEmpty || $0.localizedCaseInsensitiveContains(typed) }
    }

    public func toggleSpeaker(_ name: String) {
        speakerFilter = speakerFilter == name ? nil : name
        findMatch = 0
    }

    public func toggleSpeaker(at position: Int) {
        let shares = speakerShares
        guard tab == .transcript, shares.indices.contains(position) else { return }
        toggleSpeaker(shares[position].speaker.name)
    }

    public func backOutOrClose() {
        if speakerFilter != nil {
            speakerFilter = nil
        } else {
            close()
        }
    }

    public func startRename(_ name: String) {
        guard hasTranscript, focus.layer == .meeting || focus.layer == .transcriptFind else { return }
        if focus.layer == .transcriptFind { closeFind() }
        renamingSpeaker = name
        renameText = ""
        focus.push(.speakerRename)
    }

    public var renameTarget: String? { speakerFilter ?? speakerShares.first?.speaker.name }

    public func startRenameFocused() {
        guard tab == .transcript, let name = renameTarget else { return }
        startRename(name)
    }

    public func moveRenameChoice(by offset: Int) {
        let count = renameChoices.count
        guard count > 0 else { return }
        renameChoice = max(0, min(count - 1, renameChoice + offset))
    }

    public func commitRename() {
        let choices = renameChoices
        let typed = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = choices.isEmpty ? typed : choices[min(renameChoice, choices.count - 1)]
        rename(to: name, choseSuggestion: !choices.isEmpty)
    }

    public func cancelRename() {
        endRename(cancelled: true)
    }

    private func endRename(cancelled: Bool) {
        focus.remove(.speakerRename, cancelled: cancelled)
        renamingSpeaker = nil
        renameText = ""
    }

    public func rename(to newName: String, choseSuggestion: Bool = true) {
        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let old = renamingSpeaker, let id = detail?.meeting.id else { return }
        let changes = !name.isEmpty && name != old
        endRename(cancelled: !changes)
        guard changes, hasTranscript else { return }
        activity.log("meeting.speaker_renamed", target: .meeting(id), p: ["chose_suggestion": .bool(choseSuggestion)])
        sendRename(from: old, to: name, in: id)
    }

    private func sendRename(from old: String, to name: String, in id: MeetingID) {
        let before = detail?.meeting.id == id ? detail?.transcript : nil
        if let before {
            detail?.transcript = Self.renamed(before, from: old, to: name)
            if speakerFilter == old { speakerFilter = name }
        }
        let pipeline = pipeline
        let timeout = timeout
        Task { [weak self] in
            do {
                try await Deadline.run(within: timeout) { try await pipeline.renameSpeaker(old, to: name, in: id) }
            } catch {
                StateLog.state.error("Speaker wasn't renamed: \(String(describing: error), privacy: .public)")
                guard let self else { return }
                if let before, self.detail?.meeting.id == id {
                    self.detail?.transcript = before
                    if self.speakerFilter == name { self.speakerFilter = old }
                }
                self.actions?.failed("Couldn't rename \(old)", event: "meeting.speaker_renamed") { [weak self] in
                    self?.sendRename(from: old, to: name, in: id)
                }
            }
        }
    }

    private static func renamed(_ transcript: Transcript, from old: String, to name: String) -> Transcript {
        var renamed = transcript
        for index in renamed.lines.indices where renamed.lines[index].speaker.name == old {
            renamed.lines[index].speaker.name = name
        }
        return renamed
    }
}
