import Foundation
import CoreAudio

/// Event-driven CoreAudio output activity detector (zero polling timers).
/// Listens to `kAudioHardwarePropertyDevices` and per-output-device
/// `kAudioDevicePropertyDeviceIsRunningSomewhere` notifications on a dedicated serial queue.
final class MusicDetector {
    static let shared = MusicDetector()

    /// Current debounced playback state. Updated on `DispatchQueue.main`.
    private(set) var isPlayingMusic: Bool = false

    /// Invoked on `DispatchQueue.main` whenever `isPlayingMusic` changes.
    var onMusicStateChanged: ((Bool) -> Void)?

    private let queue = DispatchQueue(label: "com.kang.kkpaw.music")
    private let startDebounceInterval: TimeInterval = 1.2

    // State guarded exclusively by `queue`
    private var isStarted = false
    private var reportedPlaying = false
    private var pendingStartWorkItem: DispatchWorkItem?
    private var devicesListenerBlock: AudioObjectPropertyListenerBlock?
    private var deviceListenerBlocks: [AudioDeviceID: AudioObjectPropertyListenerBlock] = [:]

    private static let systemObjectID = AudioObjectID(kAudioObjectSystemObject)

    private static let devicesAddress = AudioObjectPropertyAddress(
        mSelector: kAudioHardwarePropertyDevices,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: 0
    )

    private static let runningSomewhereAddress = AudioObjectPropertyAddress(
        mSelector: kAudioDevicePropertyDeviceIsRunningSomewhere,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: 0
    )

    private init() {}

    func start() {
        queue.async { [weak self] in
            guard let self, !self.isStarted else { return }
            self.isStarted = true

            var address = Self.devicesAddress
            let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
                guard let self, self.isStarted else { return }
                self.refreshOutputDeviceListenersOnQueue()
                self.evaluatePlaybackStateOnQueue()
            }
            let status = AudioObjectAddPropertyListenerBlock(
                Self.systemObjectID,
                &address,
                self.queue,
                block
            )
            if status == noErr {
                self.devicesListenerBlock = block
            }

            self.refreshOutputDeviceListenersOnQueue()
            self.evaluatePlaybackStateOnQueue()
        }
    }

    func stop() {
        var shouldResetMainState = false
        queue.sync {
            guard isStarted else { return }
            isStarted = false

            pendingStartWorkItem?.cancel()
            pendingStartWorkItem = nil

            if let block = devicesListenerBlock {
                var address = Self.devicesAddress
                AudioObjectRemovePropertyListenerBlock(
                    Self.systemObjectID,
                    &address,
                    queue,
                    block
                )
                devicesListenerBlock = nil
            }

            for (deviceID, block) in deviceListenerBlocks {
                var address = Self.runningSomewhereAddress
                AudioObjectRemovePropertyListenerBlock(
                    deviceID,
                    &address,
                    queue,
                    block
                )
            }
            deviceListenerBlocks.removeAll()

            if reportedPlaying {
                reportedPlaying = false
                shouldResetMainState = true
            }
        }

        if shouldResetMainState {
            if Thread.isMainThread {
                isPlayingMusic = false
                onMusicStateChanged?(false)
            } else {
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    self.isPlayingMusic = false
                    self.onMusicStateChanged?(false)
                }
            }
        }
    }

    // MARK: - Queue-Isolated CoreAudio Helpers

    private func refreshOutputDeviceListenersOnQueue() {
        let currentOutputIDs = Set(fetchOutputDeviceIDs())

        // Detach listeners from removed / no-longer-output devices
        for deviceID in Array(deviceListenerBlocks.keys) where !currentOutputIDs.contains(deviceID) {
            if let block = deviceListenerBlocks.removeValue(forKey: deviceID) {
                var address = Self.runningSomewhereAddress
                AudioObjectRemovePropertyListenerBlock(deviceID, &address, queue, block)
            }
        }

        // Attach listeners to newly discovered output devices
        for deviceID in currentOutputIDs where deviceListenerBlocks[deviceID] == nil {
            var address = Self.runningSomewhereAddress
            let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
                guard let self, self.isStarted else { return }
                self.evaluatePlaybackStateOnQueue()
            }
            let status = AudioObjectAddPropertyListenerBlock(deviceID, &address, queue, block)
            if status == noErr {
                deviceListenerBlocks[deviceID] = block
            }
        }
    }

    private func evaluatePlaybackStateOnQueue() {
        guard isStarted else { return }
        let anyRunning = deviceListenerBlocks.keys.contains { isDeviceRunning($0) }

        if anyRunning {
            if reportedPlaying || pendingStartWorkItem != nil {
                return
            }
            let workItem = DispatchWorkItem { [weak self] in
                guard let self, self.isStarted else { return }
                self.pendingStartWorkItem = nil
                let stillRunning = self.deviceListenerBlocks.keys.contains { self.isDeviceRunning($0) }
                if stillRunning {
                    self.publishStateOnQueue(true)
                }
            }
            pendingStartWorkItem = workItem
            queue.asyncAfter(deadline: .now() + startDebounceInterval, execute: workItem)
        } else {
            pendingStartWorkItem?.cancel()
            pendingStartWorkItem = nil
            publishStateOnQueue(false)
        }
    }

    private func publishStateOnQueue(_ playing: Bool) {
        guard playing != reportedPlaying else { return }
        reportedPlaying = playing
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.isPlayingMusic = playing
            self.onMusicStateChanged?(playing)
        }
    }

    private func fetchOutputDeviceIDs() -> [AudioDeviceID] {
        var address = Self.devicesAddress
        var dataSize: UInt32 = 0
        let sizeStatus = AudioObjectGetPropertyDataSize(
            Self.systemObjectID,
            &address,
            0,
            nil,
            &dataSize
        )
        guard sizeStatus == noErr, dataSize > 0 else { return [] }

        let count = Int(dataSize) / MemoryLayout<AudioDeviceID>.size
        var deviceIDs = [AudioDeviceID](repeating: 0, count: count)
        let dataStatus = AudioObjectGetPropertyData(
            Self.systemObjectID,
            &address,
            0,
            nil,
            &dataSize,
            &deviceIDs
        )
        guard dataStatus == noErr else { return [] }

        return deviceIDs.filter { hasOutputStreams($0) }
    }

    private func hasOutputStreams(_ deviceID: AudioDeviceID) -> Bool {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreams,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: 0
        )
        var dataSize: UInt32 = 0
        let status = AudioObjectGetPropertyDataSize(deviceID, &address, 0, nil, &dataSize)
        return status == noErr && dataSize > 0
    }

    private func isDeviceRunning(_ deviceID: AudioDeviceID) -> Bool {
        var address = Self.runningSomewhereAddress
        var isRunning: UInt32 = 0
        var dataSize = UInt32(MemoryLayout<UInt32>.size)
        let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &dataSize, &isRunning)
        return status == noErr && isRunning != 0
    }
}
