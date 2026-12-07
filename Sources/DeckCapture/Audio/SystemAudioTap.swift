import AudioToolbox
import CoreAudio
import Foundation

final class SystemAudioTap {
    private(set) var ring: SampleRing?
    private var tapID = HAL.unknown
    private var aggregateID = HAL.unknown
    private var procID: AudioDeviceIOProcID?
    private var lastReadings: RateReadings?

    var isAlive: Bool {
        aggregateID != HAL.unknown && HAL.get(aggregateID, kAudioDevicePropertyDeviceIsAlive, default: UInt32(0)) != 0
    }

    func start() throws(CaptureError) {
        do {
            try build()
        } catch {
            stop()
            throw error
        }
    }

    func stop() {
        if aggregateID != HAL.unknown {
            if let procID {
                AudioDeviceStop(aggregateID, procID)
                AudioDeviceDestroyIOProcID(aggregateID, procID)
            }
            AudioHardwareDestroyAggregateDevice(aggregateID)
        }
        if tapID != HAL.unknown { AudioHardwareDestroyProcessTap(tapID) }
        procID = nil
        aggregateID = HAL.unknown
        tapID = HAL.unknown
    }

    private func build() throws(CaptureError) {
        let own = HAL.processObject(for: getpid())
        let description = CATapDescription(stereoGlobalTapButExcludeProcesses: own == HAL.unknown ? [] : [own])
        description.uuid = UUID()
        description.name = "Deck"
        description.isPrivate = true
        description.muteBehavior = .unmuted
        var tap = HAL.unknown
        try HAL.check(AudioHardwareCreateProcessTap(description, &tap), "Creating the system audio tap")
        tapID = tap

        let format = HAL.get(tap, kAudioTapPropertyFormat, default: AudioStreamBasicDescription())
        guard format.mFormatID == kAudioFormatLinearPCM, format.mFormatFlags & kAudioFormatFlagIsFloat != 0 else {
            throw .systemAudioUnavailable(step: "Reading the system audio format", status: kAudioHardwareUnsupportedOperationError)
        }

        var aggregate = HAL.unknown
        try HAL.check(
            AudioHardwareCreateAggregateDevice(aggregateConfiguration(tapUID: description.uuid.uuidString) as CFDictionary, &aggregate),
            "Creating the capture device"
        )
        aggregateID = aggregate
        let ring = SampleRing(sampleRate: currentRate() ?? 48_000)
        self.ring = ring

        var proc: AudioDeviceIOProcID?
        let status = AudioDeviceCreateIOProcIDWithBlock(&proc, aggregate, nil) { _, input, _, _, _ in
            let buffers = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input))
            guard let buffer = buffers.last, let data = buffer.mData, buffer.mNumberChannels > 0 else { return }
            let channels = Int(buffer.mNumberChannels)
            let frames = Int(buffer.mDataByteSize) / (MemoryLayout<Float>.size * channels)
            ring.write(interleaved: data.assumingMemoryBound(to: Float.self), frames: frames, channels: channels)
        }
        try HAL.check(status, "Creating the system audio callback")
        procID = proc
        isolateTapInput(aggregate: aggregate, proc: proc)
        try HAL.check(AudioDeviceStart(aggregate, proc), "Starting system audio capture")
        AudioCaptureAccess.noteTapStarted()
    }

    // The IOProc reads the tap's stream, so that stream's virtual format is what the buffers really are.
    // The aggregate's nominal rate follows its clock device and can disagree with it.
    func currentRate() -> Double? {
        guard aggregateID != HAL.unknown else { return nil }
        let rates = RateReadings(
            stream: tapStream().map { HAL.get($0, kAudioStreamPropertyVirtualFormat, default: AudioStreamBasicDescription()).mSampleRate },
            tap: tapID == HAL.unknown ? nil : HAL.get(tapID, kAudioTapPropertyFormat, default: AudioStreamBasicDescription()).mSampleRate,
            nominal: HAL.get(aggregateID, kAudioDevicePropertyNominalSampleRate, default: Float64(0)),
            actual: HAL.get(aggregateID, kAudioDevicePropertyActualSampleRate, default: Float64(0))
        )
        if rates != lastReadings {
            lastReadings = rates
            CaptureLog.logger.notice("System audio rates: \(rates.description, privacy: .public)")
        }
        return rates.best
    }

    func rateListeners(queue: DispatchQueue, handler: @escaping @Sendable () -> Void) -> [HALListener] {
        var targets: [(AudioObjectID, AudioObjectPropertySelector)] = []
        if aggregateID != HAL.unknown { targets.append((aggregateID, kAudioDevicePropertyNominalSampleRate)) }
        if tapID != HAL.unknown { targets.append((tapID, kAudioTapPropertyFormat)) }
        if let stream = tapStream() { targets.append((stream, kAudioStreamPropertyVirtualFormat)) }
        return targets.compactMap { HALListener(object: $0.0, selector: $0.1, queue: queue, handler: handler) }
    }

    private func tapStream() -> AudioObjectID? {
        guard aggregateID != HAL.unknown else { return nil }
        return HAL.objectList(aggregateID, kAudioDevicePropertyStreams, scope: kAudioObjectPropertyScopeInput).last
    }

    private func aggregateConfiguration(tapUID: String) -> [String: Any] {
        var config: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Deck Capture",
            kAudioAggregateDeviceUIDKey: "com.matejgerek.deck.capture.\(UUID().uuidString)",
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: tapUID, kAudioSubTapDriftCompensationKey: true]],
        ]
        let output = HAL.defaultOutputDevice()
        if output != HAL.unknown, let outputUID = HAL.string(output, kAudioDevicePropertyDeviceUID) {
            config[kAudioAggregateDeviceMainSubDeviceKey] = outputUID
            config[kAudioAggregateDeviceClockDeviceKey] = outputUID
            config[kAudioAggregateDeviceSubDeviceListKey] = [[kAudioSubDeviceUIDKey: outputUID]]
        }
        return config
    }

    // The aggregate's inputs are the output device's own inputs followed by the tap. Opening a headset's
    // microphone here would drop Bluetooth headphones into low-quality call mode, so only the tap stays on.
    private func isolateTapInput(aggregate: AudioObjectID, proc: AudioDeviceIOProcID?) {
        let count = HAL.objectList(aggregate, kAudioDevicePropertyStreams, scope: kAudioObjectPropertyScopeInput).count
        guard count > 1, let proc else { return }
        let size = MemoryLayout<AudioHardwareIOProcStreamUsage>.size + MemoryLayout<UInt32>.stride * (count - 1)
        let raw = UnsafeMutableRawPointer.allocate(
            byteCount: size,
            alignment: MemoryLayout<AudioHardwareIOProcStreamUsage>.alignment
        )
        defer { raw.deallocate() }
        let usage = raw.bindMemory(to: AudioHardwareIOProcStreamUsage.self, capacity: 1)
        usage.pointee.mIOProc = unsafeBitCast(proc, to: UnsafeMutableRawPointer.self)
        usage.pointee.mNumberStreams = UInt32(count)
        withUnsafeMutablePointer(to: &usage.pointee.mStreamIsOn) { first in
            first.withMemoryRebound(to: UInt32.self, capacity: count) { flags in
                for index in 0..<count { flags[index] = index == count - 1 ? 1 : 0 }
            }
        }
        var addr = HAL.address(kAudioDevicePropertyIOProcStreamUsage, scope: kAudioObjectPropertyScopeInput)
        let status = AudioObjectSetPropertyData(aggregate, &addr, 0, nil, UInt32(size), raw)
        if status != noErr {
            CaptureLog.logger.error("Could not switch off the output device's inputs (\(HAL.fourCC(status), privacy: .public))")
        }
    }
}
