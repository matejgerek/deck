import CoreAudio
import Foundation

final class MicActivityMonitor: @unchecked Sendable {
    let broadcaster = Broadcaster(initial: false)
    private let queue = DispatchQueue(label: "com.matejgerek.deck.capture.mic-activity", qos: .utility)
    private let ownPID = getpid()
    private var started = false
    private var refreshPending = false
    private var systemListeners: [HALListener] = []
    private var deviceListener: HALListener?
    private var watchedDevice = HAL.unknown
    private var processListeners: [AudioObjectID: HALListener] = [:]

    private let ignoredBundlePrefixes = [
        "com.apple.corespeechd", "com.apple.assistantd", "com.apple.siri", "com.apple.SiriNCService",
        "com.apple.accessibility", "com.apple.CoreSpeech", "com.apple.hearingd",
    ]

    func start() {
        queue.async { [self] in
            guard !started else { return }
            started = true
            for selector in [kAudioHardwarePropertyDefaultInputDevice, kAudioHardwarePropertyProcessObjectList] {
                if let listener = HALListener(object: HAL.system, selector: selector, queue: queue, handler: { [weak self] in
                    self?.scheduleRefresh()
                }) {
                    systemListeners.append(listener)
                }
            }
            refresh()
        }
    }

    private func scheduleRefresh() {
        guard !refreshPending else { return }
        refreshPending = true
        queue.asyncAfter(deadline: .now() + 0.15) { [self] in
            refreshPending = false
            refresh()
        }
    }

    private func refresh() {
        watchDefaultInput()
        let active = otherProcessIsRecording()
        if active != broadcaster.latest { broadcaster.yield(active) }
    }

    private func watchDefaultInput() {
        let device = HAL.defaultInputDevice()
        guard device != watchedDevice else { return }
        watchedDevice = device
        deviceListener = device == HAL.unknown ? nil : HALListener(
            object: device,
            selector: kAudioDevicePropertyDeviceIsRunningSomewhere,
            queue: queue
        ) { [weak self] in
            self?.scheduleRefresh()
        }
    }

    private func otherProcessIsRecording() -> Bool {
        let processes = HAL.objectList(HAL.system, kAudioHardwarePropertyProcessObjectList)
        guard !processes.isEmpty else {
            return watchedDevice != HAL.unknown
                && HAL.get(watchedDevice, kAudioDevicePropertyDeviceIsRunningSomewhere, default: UInt32(0)) != 0
        }
        let live = Set(processes)
        for id in processListeners.keys where !live.contains(id) { processListeners[id] = nil }
        var active = false
        for id in processes {
            if processListeners[id] == nil {
                processListeners[id] = HALListener(object: id, selector: kAudioProcessPropertyIsRunningInput, queue: queue) {
                    [weak self] in self?.scheduleRefresh()
                }
            }
            let pid = HAL.get(id, kAudioProcessPropertyPID, default: pid_t(-1))
            guard pid > 0, pid != ownPID else { continue }
            guard HAL.get(id, kAudioProcessPropertyIsRunningInput, default: UInt32(0)) != 0 else { continue }
            let bundle = HAL.string(id, kAudioProcessPropertyBundleID) ?? ""
            if !ignoredBundlePrefixes.contains(where: { bundle.hasPrefix($0) }) { active = true }
        }
        return active
    }
}
