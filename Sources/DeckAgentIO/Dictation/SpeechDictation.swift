@preconcurrency import AVFoundation
import DeckCore
import Foundation
import Speech

public actor SpeechDictation: Dictation {
    private static let prepareLimit: Duration = .seconds(10)
    private static let finishLimit: Duration = .seconds(5)
    private static let installLimit: Duration = .seconds(300)
    private static let tapFrames: AVAudioFrameCount = 4096

    private var opening: DictationSession?
    private var session: DictationSession?
    private var generation = 0
    private var installing: Set<String> = []
    private var supported: [String: Locale] = [:]
    private var installed: Set<String> = []
    private var audio: DictationAudio?

    public init() {}

    // Readies everything a press needs without turning the microphone on, so the first press starts as fast as later ones.
    public func prewarm(locale: Locale) async {
        guard opening == nil, session == nil, SpeechTranscriber.isAvailable,
              AVCaptureDevice.authorizationStatus(for: .audio) == .authorized,
              let resolved = try? await supportedLocale(for: locale) else { return }
        let transcriber = Self.transcriber(for: resolved)
        guard await AssetInventory.status(forModules: [transcriber]) == .installed else { return }
        installed.insert(resolved.identifier)
        guard opening == nil, session == nil, let ready = try? await audio(for: transcriber, locale: resolved) else { return }
        let analyzer = Self.analyzer(for: transcriber)
        try? await Self.prepare(analyzer, format: ready.target)
        await analyzer.cancelAndFinishNow()
        AgentIOLog.logger.notice("Dictation prewarmed")
    }

    public func start(locale: Locale) async throws(DictationError) -> AsyncStream<String> {
        let pressed = ContinuousClock.now
        generation += 1
        let current = generation
        await release()
        guard SpeechTranscriber.isAvailable else { throw .unavailable }
        let resolved = try await supportedLocale(for: locale)
        try await Self.requireMicrophone()
        let transcriber = Self.transcriber(for: resolved)
        try await requireAssets(for: transcriber, locale: resolved)
        let ready = try await audio(for: transcriber, locale: resolved)
        guard current == generation, !Task.isCancelled else { return Self.ended() }

        let (input, inputSink) = AsyncStream<AnalyzerInput>.makeStream()
        try capture(with: ready, into: inputSink)
        let capturing = ContinuousClock.now - pressed
        let analyzer = Self.analyzer(for: transcriber)
        let (partials, partialsSink) = AsyncStream<String>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let transcript = Task { await Self.collect(transcriber, into: partialsSink) }
        let started = DictationSession(
            engine: ready.engine,
            analyzer: analyzer,
            input: inputSink,
            partials: partialsSink,
            transcript: transcript
        )
        opening = started
        do {
            try await Self.prepare(analyzer, format: ready.target)
            guard current == generation else { return Self.ended() }
            try await analyzer.start(inputSequence: input)
        } catch {
            guard current == generation else { return Self.ended() }
            AgentIOLog.logger.error("Dictation could not start: \(String(describing: error), privacy: .public)")
            await release()
            throw error as? DictationError ?? .audioFailed
        }
        guard current == generation else { return Self.ended() }
        opening = nil
        session = started
        let analyzing = ContinuousClock.now - pressed
        AgentIOLog.logger.notice(
            "Dictation capturing after \(Int(capturing / .milliseconds(1))) ms, analyzing after \(Int(analyzing / .milliseconds(1))) ms"
        )
        return partials
    }

    public func finish() async throws(DictationError) -> String {
        generation += 1
        guard let finishing = session else {
            await release()
            return ""
        }
        session = nil
        finishing.stopAudio()
        let analyzer = finishing.analyzer
        let finalized: Bool?
        do {
            finalized = try await Deadline.run(Self.finishLimit, onTimeout: { await analyzer.cancelAndFinishNow() }, operation: {
                try await analyzer.finalizeAndFinishThroughEndOfInput()
                return true
            })
        } catch {
            AgentIOLog.logger.error("Dictation could not finish: \(error.localizedDescription, privacy: .public)")
            await finishing.cancel()
            throw .unavailable
        }
        guard finalized != nil else {
            await finishing.cancel()
            throw .timedOut
        }
        let text = await finishing.transcript.value
        finishing.partials.finish()
        return text
    }

    public func cancel() async {
        generation += 1
        await release()
    }

    // The tap comes off before the first suspension, so a start that runs meanwhile finds the engine free.
    private func release() async {
        guard let released = opening ?? session else { return }
        opening = nil
        session = nil
        released.stopAudio()
        await released.cancel()
    }

    // Audio starts before the analyzer is ready; the input stream holds what the microphone hears meanwhile.
    private func capture(with ready: DictationAudio, into sink: AsyncStream<AnalyzerInput>.Continuation) throws(DictationError) {
        guard let tap = AudioTap.block(from: ready.source, to: ready.target, into: sink) else { throw .audioFailed }
        let input = ready.engine.inputNode
        input.installTap(onBus: 0, bufferSize: Self.tapFrames, format: ready.source, block: tap)
        do {
            try ready.engine.start()
        } catch {
            input.removeTap(onBus: 0)
            audio = nil
            sink.finish()
            AgentIOLog.logger.error("Microphone could not start: \(error.localizedDescription, privacy: .public)")
            throw .audioFailed
        }
    }

    private func audio(for transcriber: SpeechTranscriber, locale: Locale) async throws(DictationError) -> DictationAudio {
        if let audio, audio.fits(locale.identifier) { return audio }
        let engine = audio?.engine ?? AVAudioEngine()
        let source = engine.inputNode.outputFormat(forBus: 0)
        guard source.sampleRate > 0, source.channelCount > 0 else { throw .audioFailed }
        guard let target = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber], considering: source) else {
            throw .unavailable
        }
        let ready = DictationAudio(engine: engine, locale: locale.identifier, source: source, target: target)
        engine.prepare()
        audio = ready
        return ready
    }

    private func supportedLocale(for locale: Locale) async throws(DictationError) -> Locale {
        if let known = supported[locale.identifier] { return known }
        guard let resolved = await SpeechTranscriber.supportedLocale(equivalentTo: locale) else { throw .localeUnsupported }
        supported[locale.identifier] = resolved
        return resolved
    }

    private static func transcriber(for locale: Locale) -> SpeechTranscriber {
        SpeechTranscriber(locale: locale, transcriptionOptions: [], reportingOptions: [.volatileResults], attributeOptions: [])
    }

    private static func analyzer(for transcriber: SpeechTranscriber) -> SpeechAnalyzer {
        SpeechAnalyzer(modules: [transcriber], options: SpeechAnalyzer.Options(priority: .userInitiated, modelRetention: .processLifetime))
    }

    private func requireAssets(for transcriber: SpeechTranscriber, locale: Locale) async throws(DictationError) {
        guard !installed.contains(locale.identifier) else { return }
        switch await AssetInventory.status(forModules: [transcriber]) {
        case .installed:
            installed.insert(locale.identifier)
        case .unsupported:
            throw .localeUnsupported
        case .supported, .downloading:
            installInBackground(transcriber, key: locale.identifier)
            throw .assetsMissing
        @unknown default:
            throw .unavailable
        }
    }

    private func installInBackground(_ transcriber: SpeechTranscriber, key: String) {
        guard !installing.contains(key) else { return }
        installing.insert(key)
        Task {
            await Self.install(transcriber)
            installing.remove(key)
        }
    }

    private static func install(_ transcriber: SpeechTranscriber) async {
        do {
            guard let request = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) else { return }
            AgentIOLog.logger.notice("Installing speech assets")
            let done = try await Deadline.run(installLimit, onTimeout: { request.progress.cancel() }, operation: {
                try await request.downloadAndInstall()
                return true
            })
            if done == nil {
                AgentIOLog.logger.error("Speech asset install timed out")
            } else {
                AgentIOLog.logger.notice("Speech assets installed")
            }
        } catch {
            AgentIOLog.logger.error("Speech asset install failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private static func requireMicrophone() async throws(DictationError) {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            return
        case .notDetermined:
            guard await AVCaptureDevice.requestAccess(for: .audio) else { throw .notAuthorized }
        default:
            throw .notAuthorized
        }
    }

    private static func prepare(_ analyzer: SpeechAnalyzer, format: AVAudioFormat) async throws(DictationError) {
        let prepared: Bool?
        do {
            prepared = try await Deadline.run(prepareLimit, onTimeout: { await analyzer.cancelAndFinishNow() }, operation: {
                try await analyzer.prepareToAnalyze(in: format)
                return true
            })
        } catch {
            AgentIOLog.logger.error("Speech analyzer could not prepare: \(error.localizedDescription, privacy: .public)")
            throw .unavailable
        }
        guard prepared != nil else { throw .timedOut }
    }

    private static func collect(_ transcriber: SpeechTranscriber, into partials: AsyncStream<String>.Continuation) async -> String {
        var finalized = ""
        var volatile = ""
        do {
            for try await result in transcriber.results {
                let text = String(result.text.characters)
                if result.isFinal {
                    finalized += text
                    volatile = ""
                } else {
                    volatile = text
                }
                partials.yield((finalized + volatile).trimmingCharacters(in: .whitespacesAndNewlines))
            }
        } catch {
            AgentIOLog.logger.error("Speech results failed: \(error.localizedDescription, privacy: .public)")
        }
        return finalized.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func ended() -> AsyncStream<String> {
        AsyncStream { $0.finish() }
    }
}
