@preconcurrency import AVFoundation
import DeckCore
import Foundation
import Speech

public actor SpeechDictation: Dictation {
    private static let prepareLimit: Duration = .seconds(10)
    private static let finishLimit: Duration = .seconds(5)
    private static let installLimit: Duration = .seconds(300)
    private static let tapFrames: AVAudioFrameCount = 4096

    private var session: DictationSession?
    private var generation = 0
    private var installing: Set<String> = []

    public init() {}

    public func start(locale: Locale) async throws(DictationError) -> AsyncStream<String> {
        await session?.cancel()
        session = nil
        generation += 1
        let current = generation
        guard SpeechTranscriber.isAvailable else { throw .unavailable }
        guard let supported = await SpeechTranscriber.supportedLocale(equivalentTo: locale) else { throw .localeUnsupported }
        try await Self.requireMicrophone()
        let transcriber = SpeechTranscriber(
            locale: supported,
            transcriptionOptions: [],
            reportingOptions: [.volatileResults],
            attributeOptions: []
        )
        try await requireAssets(for: transcriber, locale: supported)
        let analyzer = SpeechAnalyzer(
            modules: [transcriber],
            options: SpeechAnalyzer.Options(priority: .userInitiated, modelRetention: .processLifetime)
        )
        let engine = AVAudioEngine()
        let source = engine.inputNode.outputFormat(forBus: 0)
        guard source.sampleRate > 0, source.channelCount > 0 else { throw .audioFailed }
        guard let target = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber], considering: source) else {
            throw .unavailable
        }
        try await Self.prepare(analyzer, format: target)
        guard current == generation else { return Self.ended() }

        let (input, inputSink) = AsyncStream<AnalyzerInput>.makeStream()
        guard let tap = AudioTap.block(from: source, to: target, into: inputSink) else { throw .audioFailed }
        let (partials, partialsSink) = AsyncStream<String>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let transcript = Task { await Self.collect(transcriber, into: partialsSink) }
        let started = DictationSession(
            engine: engine,
            analyzer: analyzer,
            input: inputSink,
            partials: partialsSink,
            transcript: transcript
        )
        do {
            try await analyzer.start(inputSequence: input)
            engine.inputNode.installTap(onBus: 0, bufferSize: Self.tapFrames, format: source, block: tap)
            engine.prepare()
            try engine.start()
        } catch {
            AgentIOLog.logger.error("Dictation could not start: \(error.localizedDescription, privacy: .public)")
            await started.cancel()
            throw .audioFailed
        }
        guard current == generation else {
            await started.cancel()
            return Self.ended()
        }
        session = started
        return partials
    }

    public func finish() async throws(DictationError) -> String {
        generation += 1
        guard let finishing = session else { return "" }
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
        guard let cancelled = session else { return }
        session = nil
        await cancelled.cancel()
    }

    private func requireAssets(for transcriber: SpeechTranscriber, locale: Locale) async throws(DictationError) {
        switch await AssetInventory.status(forModules: [transcriber]) {
        case .installed:
            return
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
