import Foundation
import AppKit
import CoreAudio

/// Event-driven CoreAudio music playback detector (zero polling timers).
/// Combines `AudioObjectAddPropertyListenerBlock` on devices & macOS 14.2+ CoreAudio Process Objects
/// (`'prs#'`, `'ppid'`, `'pbid'`, `'piro'`) with `DistributedNotificationCenter` media-pause veto,
/// strictly excluding `kkPaw` itself (`getpid()`) as well as meeting/chat/VoIP/system sounds.
final class MusicDetector {
    static let shared = MusicDetector()

    /// Current debounced playback state. Updated on `DispatchQueue.main`.
    private(set) var isPlayingMusic: Bool = false

    /// Invoked on `DispatchQueue.main` whenever `isPlayingMusic` changes.
    var onMusicStateChanged: ((Bool) -> Void)?

    private let queue = DispatchQueue(label: "com.kang.kkpaw.music")
    private let startDebounceInterval: TimeInterval = 1.0

    // State guarded exclusively by `queue`
    private var isStarted = false
    private var reportedPlaying = false
    private var pendingStartWorkItem: DispatchWorkItem?
    private var devicesListenerBlock: AudioObjectPropertyListenerBlock?
    private var deviceListenerBlocks: [AudioDeviceID: AudioObjectPropertyListenerBlock] = [:]
    private var processListListenerBlock: AudioObjectPropertyListenerBlock?
    private var processListenerBlocks: [AudioObjectID: AudioObjectPropertyListenerBlock] = [:]
    private var passivePlayerPlaying: [String: Bool] = [:]
    private var distributedObservers: [NSObjectProtocol] = []
    private var workspaceObservers: [NSObjectProtocol] = []

    private static let systemObjectID = AudioObjectID(kAudioObjectSystemObject)

    // CoreAudio Process Object fourCC selectors (macOS 14.2+)
    private static let selProcessList: AudioObjectPropertySelector = 0x7072_7323      // 'prs#'
    private static let selProcessPID: AudioObjectPropertySelector = 0x7070_6964       // 'ppid'
    private static let selProcessBundleID: AudioObjectPropertySelector = 0x7062_6964  // 'pbid'
    private static let selProcessRunOut: AudioObjectPropertySelector = 0x7069_726F    // 'piro'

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

    private static let processListAddress = AudioObjectPropertyAddress(
        mSelector: selProcessList,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: 0
    )

    private static let processRunOutAddress = AudioObjectPropertyAddress(
        mSelector: selProcessRunOut,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: 0
    )

    /// Explicit denylist of VoIP / meeting / chat / system audio bundle ID prefixes (lowercase).
    private static let excludedBundleIDs: [String] = [
        // Meeting & VoIP
        "us.zoom.xos",
        "us.zoom",
        "com.tencent.meeting",
        "com.tencent.wemeet",
        "com.voovmeeting",
        "com.electron.lark",
        "com.bytedance.lark",
        "com.larksuite",
        "com.tencent.xinwechat",
        "com.tencent.weworkmac",
        "com.tencent.qq",
        "com.alibaba.dingtalkmac",
        "com.tinyspeck.slackmacgap",
        "com.hnc.discord",
        "ru.keepcoder.telegram",
        "com.tdesktop.telegram",
        "com.microsoft.teams",
        "com.microsoft.teams2",
        "com.skype.skype",
        "cisco-systems.spark",
        "com.cisco.webexmeetingsapp",
        "com.apple.facetime",
        "com.apple.ichat",
        "com.apple.mobilesms",
        // System UI / notifications / speech / accessibility
        "com.apple.systemuiserver",
        "com.apple.finder",
        "com.apple.loginwindow",
        "com.apple.usernotificationcenter",
        "com.apple.notificationcenterui",
        "com.apple.siri",
        "com.apple.corespeech",
        "com.apple.avconference",
        "com.apple.telephonyutilities",
        "com.apple.accessibility",
        "com.apple.universalaccess",
        "com.apple.systempreferences",
        "com.apple.settings"
    ]

    private static let excludedProcessKeywords: [String] = [
        "zoom",
        "wechat",
        "wework",
        "wemeet",
        "tencentmeeting",
        "voov",
        "feishu",
        "lark",
        "dingtalk",
        "slack",
        "discord",
        "telegram",
        "facetime",
        "webex",
        "skype",
        "corespeechd",
        "systemsoundserverd",
        "avconferenced",
        "callservicesd",
        "speechsynthesisd"
    ]

    /// Trusted music, media player, and browser bundle IDs on macOS (lowercase).
    /// Subprocesses with dot-boundary suffixes (e.g. `com.spotify.client.helper`,
    /// `com.google.chrome.helper`) map cleanly back to their canonical parent entry.
    private static let allowedMediaBundleIDs: [String] = [
        // Apple Music / iTunes / Classical / Podcasts / TV / QuickTime
        "com.apple.music",
        "com.apple.itunes",
        "com.apple.podcasts",
        "com.apple.tv",
        "com.apple.quicktimeplayerx",
        // Spotify
        "com.spotify.client",
        // NetEase Cloud Music & community clients
        "com.netease.163music",
        "com.netease.cloudmusic",
        "io.github.qier222.yesplaymusic",
        "com.yesplaymusic.app",
        "com.imsyy.splayer",
        "com.splayer.app",
        // QQ Music
        "com.tencent.qqmusicmac",
        "com.tencent.qqmusic",
        // KuGou / KuWo / Soda Music (汽水音乐)
        "com.kugou.mac.music",
        "com.kugou.kugoumusic",
        "com.kugou.mac",
        "cn.kuwo.kuwomusic",
        "com.kuwo.mac",
        "com.sodamusic.app",
        "com.luna.music",
        "com.bytedance.sodamusic",
        "com.bytedance.qishuimusic",
        // Cider / YouTube Music / Streaming & Hi-Fi Players
        "sh.cider.cider",
        "com.cidercollective.cider",
        "app.cider.genten",
        "com.github.th-ch.youtube-music",
        "app.ytmdesktop.ytmdesktop",
        "com.ytmdesktop.app",
        "com.tidal.desktop",
        "com.deezer.deezer-desktop",
        "com.qobuz.qobuzdesktop",
        "com.amazon.music",
        "cn.toside.music.desktop",
        "com.musicfree.desktop",
        "com.listen1.desktop",
        "org.jeffvli.feishin",
        "com.foobar2000.mac",
        "com.coppertino.vox",
        "com.swinsian.swinsian",
        "com.roon.roon",
        "com.audirvana.audirvana-studio",
        "com.audirvana.audirvana-origin",
        "org.strawberrymusicplayer.strawberry",
        "org.clementine-player.clementine",
        "com.digipine.pineplayer",
        // Local Video & Media Players
        "com.colliderli.iina",
        "org.videolan.vlc",
        "io.mpv",
        "com.firecore.infuse",
        "com.movist.movistpro",
        "com.movist.movist",
        "com.eltima.elmediaplayer",
        // Web Browsers (including Safari's WebKit GPU audio process & Chromium/Gecko helpers)
        "com.apple.safari",
        "com.apple.safaritechnologypreview",
        "com.apple.webkit.gpu",
        "com.apple.webkit.webcontent",
        "com.google.chrome",
        "com.google.chrome.canary",
        "org.chromium.chromium",
        "com.microsoft.edgemac",
        "company.thebrowser.browser",
        "company.thebrowser.dia",
        "org.mozilla.firefox",
        "org.mozilla.nightly",
        "org.mozilla.plugincontainer",
        "app.zen-browser.zen",
        "one.ablaze.floorp",
        "com.brave.browser",
        "com.vivaldi.vivaldi",
        "com.operasoftware.opera",
        "com.operasoftware.operagx",
        "com.kagi.kagimacos",
        "com.duckduckgo.macos.browser"
    ]

    private static let allowedProcessNameKeywords: [String] = [
        "apple music",
        "spotify",
        "netease",
        "cloudmusic",
        "网易云音乐",
        "qqmusic",
        "qq音乐",
        "kugou",
        "酷狗",
        "kuwo",
        "酷我",
        "sodamusic",
        "汽水音乐",
        "yesplaymusic",
        "splayer",
        "cider",
        "foobar2000",
        "audirvana",
        "swinsian",
        "roon",
        "iina",
        "vlc",
        "mpv",
        "infuse",
        "quicktime",
        "safari",
        "webkit",
        "chrome",
        "chromium",
        "microsoft edge",
        "firefox",
        "brave",
        "arc",
        "vivaldi",
        "opera"
    ]

    private init() {}

    func start() {
        queue.async { [weak self] in
            guard let self, !self.isStarted else { return }
            self.isStarted = true

            self.registerNotificationObserversOnQueue()

            var devAddr = Self.devicesAddress
            let devBlock: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
                guard let self, self.isStarted else { return }
                self.refreshOutputDeviceListenersOnQueue()
                self.evaluatePlaybackStateOnQueue()
            }
            if AudioObjectAddPropertyListenerBlock(Self.systemObjectID, &devAddr, self.queue, devBlock) == noErr {
                self.devicesListenerBlock = devBlock
            }

            var procListAddr = Self.processListAddress
            if AudioObjectHasProperty(Self.systemObjectID, &procListAddr) {
                let procListBlock: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
                    guard let self, self.isStarted else { return }
                    self.refreshProcessListenersOnQueue()
                    self.evaluatePlaybackStateOnQueue()
                }
                if AudioObjectAddPropertyListenerBlock(Self.systemObjectID, &procListAddr, self.queue, procListBlock) == noErr {
                    self.processListListenerBlock = procListBlock
                }
                self.refreshProcessListenersOnQueue()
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

            unregisterNotificationObserversOnQueue()

            if let block = devicesListenerBlock {
                var address = Self.devicesAddress
                AudioObjectRemovePropertyListenerBlock(Self.systemObjectID, &address, queue, block)
                devicesListenerBlock = nil
            }

            for (deviceID, block) in deviceListenerBlocks {
                var address = Self.runningSomewhereAddress
                AudioObjectRemovePropertyListenerBlock(deviceID, &address, queue, block)
            }
            deviceListenerBlocks.removeAll()

            if let block = processListListenerBlock {
                var address = Self.processListAddress
                AudioObjectRemovePropertyListenerBlock(Self.systemObjectID, &address, queue, block)
                processListListenerBlock = nil
            }

            for (procObj, block) in processListenerBlocks {
                var address = Self.processRunOutAddress
                AudioObjectRemovePropertyListenerBlock(procObj, &address, queue, block)
            }
            processListenerBlocks.removeAll()
            passivePlayerPlaying.removeAll()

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

    // MARK: - Process Classification & Self-PID Exclusion

    /// Returns the canonical bundle ID when `rawBundleID` matches a known music/media/browser app
    /// (allowing dot-boundary helper subprocesses), or `nil` otherwise.
    static func matchedMediaBundleID(_ rawBundleID: String) -> String? {
        let bid = rawBundleID.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !bid.isEmpty else { return nil }

        for excluded in excludedBundleIDs {
            if bid == excluded || bid.hasPrefix(excluded + ".") {
                return nil
            }
        }
        for entry in allowedMediaBundleIDs {
            if bid == entry || bid.hasPrefix(entry + ".") {
                return entry
            }
        }
        return nil
    }

    /// Evaluates whether an active CoreAudio client process qualifies as music/media playback.
    /// Always rejects `ownPID` (`getpid()`) and `kkPaw` itself so switch clicks & purr never trigger headphones.
    static func isEligibleMusicProcess(
        pid: pid_t,
        ownPID: pid_t = getpid(),
        bundleID: String?,
        processName: String?,
        passiveStates: [String: Bool] = [:]
    ) -> Bool {
        if pid <= 0 || pid == ownPID {
            return false
        }

        let ownBid = (Bundle.main.bundleIdentifier ?? "com.kang.kkpaw").lowercased()
        let rawBid = (bundleID ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !rawBid.isEmpty {
            if rawBid == ownBid || rawBid == "com.kang.kkpaw" {
                return false
            }
            for excluded in excludedBundleIDs {
                if rawBid == excluded || rawBid.hasPrefix(excluded + ".") {
                    return false
                }
            }
        }

        let lowerName = (processName ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !lowerName.isEmpty {
            if lowerName == "kkpaw" || lowerName == "kkcat" || lowerName == "kurocat" {
                return false
            }
            for kw in excludedProcessKeywords where lowerName.contains(kw) {
                return false
            }
        }

        if let canonical = matchedMediaBundleID(rawBid) {
            // Respect explicit Paused/Stopped veto from DistributedNotificationCenter when a player
            // keeps its CoreAudio output unit open with silence after pausing.
            if passiveStates[canonical] == false {
                return false
            }
            return true
        }

        if !lowerName.isEmpty {
            if lowerName == "qq" {
                return false
            }
            for kw in allowedProcessNameKeywords where lowerName.contains(kw) {
                return true
            }
        }

        return false
    }

    // MARK: - Passive Media Notification & Workspace Observers

    private func registerNotificationObserversOnQueue() {
        unregisterNotificationObserversOnQueue()

        let dnc = DistributedNotificationCenter.default()
        let mappings: [(name: String, canonicalBundleID: String)] = [
            ("com.apple.Music.playerInfo", "com.apple.music"),
            ("com.apple.iTunes.playerInfo", "com.apple.itunes"),
            ("com.spotify.client.PlaybackStateChanged", "com.spotify.client")
        ]

        for mapping in mappings {
            let obs = dnc.addObserver(forName: Notification.Name(mapping.name), object: nil, queue: nil) { [weak self] note in
                guard let self,
                      let state = note.userInfo?["Player State"] as? String else { return }
                let parsed: Bool?
                switch state {
                case "Playing":
                    parsed = true
                case "Paused", "Stopped":
                    parsed = false
                default:
                    parsed = nil
                }
                guard let isPlaying = parsed else { return }
                self.queue.async { [weak self] in
                    guard let self, self.isStarted else { return }
                    self.passivePlayerPlaying[mapping.canonicalBundleID] = isPlaying
                    self.evaluatePlaybackStateOnQueue()
                }
            }
            distributedObservers.append(obs)
        }

        let wsnc = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            let obs = wsnc.addObserver(forName: name, object: nil, queue: nil) { [weak self] note in
                guard let self,
                      let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                      let bid = app.bundleIdentifier,
                      let canonical = Self.matchedMediaBundleID(bid) else { return }
                self.queue.async { [weak self] in
                    guard let self, self.isStarted else { return }
                    self.passivePlayerPlaying.removeValue(forKey: canonical)
                    self.evaluatePlaybackStateOnQueue()
                }
            }
            workspaceObservers.append(obs)
        }
    }

    private func unregisterNotificationObserversOnQueue() {
        let dnc = DistributedNotificationCenter.default()
        for obs in distributedObservers {
            dnc.removeObserver(obs)
        }
        distributedObservers.removeAll()

        let wsnc = NSWorkspace.shared.notificationCenter
        for obs in workspaceObservers {
            wsnc.removeObserver(obs)
        }
        workspaceObservers.removeAll()
    }

    private func cleanedPassiveStatesOnQueue() -> [String: Bool] {
        guard !passivePlayerPlaying.isEmpty else { return [:] }
        var cleaned: [String: Bool] = [:]
        for (canonical, state) in passivePlayerPlaying {
            let checkBid: String
            switch canonical {
            case "com.apple.music":  checkBid = "com.apple.Music"
            case "com.apple.itunes": checkBid = "com.apple.iTunes"
            default:                 checkBid = canonical
            }
            if !NSRunningApplication.runningApplications(withBundleIdentifier: checkBid).isEmpty
                || !NSRunningApplication.runningApplications(withBundleIdentifier: canonical).isEmpty {
                cleaned[canonical] = state
            } else {
                passivePlayerPlaying.removeValue(forKey: canonical)
            }
        }
        return cleaned
    }

    // MARK: - Queue-Isolated CoreAudio Listeners & Evaluation

    private func refreshOutputDeviceListenersOnQueue() {
        let currentOutputIDs = Set(fetchOutputDeviceIDs())

        for deviceID in Array(deviceListenerBlocks.keys) where !currentOutputIDs.contains(deviceID) {
            if let block = deviceListenerBlocks.removeValue(forKey: deviceID) {
                var address = Self.runningSomewhereAddress
                AudioObjectRemovePropertyListenerBlock(deviceID, &address, queue, block)
            }
        }

        for deviceID in currentOutputIDs where deviceListenerBlocks[deviceID] == nil {
            var address = Self.runningSomewhereAddress
            let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
                guard let self, self.isStarted else { return }
                self.evaluatePlaybackStateOnQueue()
            }
            if AudioObjectAddPropertyListenerBlock(deviceID, &address, queue, block) == noErr {
                deviceListenerBlocks[deviceID] = block
            }
        }
    }

    private func refreshProcessListenersOnQueue() {
        guard let procObjs = fetchProcessObjectIDs() else { return }
        let ownPID = getpid()
        let currentSet = Set(procObjs)

        for obj in Array(processListenerBlocks.keys) where !currentSet.contains(obj) {
            if let block = processListenerBlocks.removeValue(forKey: obj) {
                var address = Self.processRunOutAddress
                AudioObjectRemovePropertyListenerBlock(obj, &address, queue, block)
            }
        }

        for obj in currentSet where processListenerBlocks[obj] == nil {
            if let pid = queryProcessPID(obj), pid == ownPID {
                continue
            }
            var address = Self.processRunOutAddress
            guard AudioObjectHasProperty(obj, &address) else { continue }
            let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
                guard let self, self.isStarted else { return }
                self.evaluatePlaybackStateOnQueue()
            }
            if AudioObjectAddPropertyListenerBlock(obj, &address, queue, block) == noErr {
                processListenerBlocks[obj] = block
            }
        }
    }

    private func evaluatePlaybackStateOnQueue() {
        guard isStarted else { return }
        let musicActive = isMusicCurrentlyActiveOnQueue()

        if musicActive {
            if reportedPlaying || pendingStartWorkItem != nil {
                return
            }
            let workItem = DispatchWorkItem { [weak self] in
                guard let self, self.isStarted else { return }
                self.pendingStartWorkItem = nil
                if self.isMusicCurrentlyActiveOnQueue() {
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

    private func isMusicCurrentlyActiveOnQueue() -> Bool {
        let passiveStates = cleanedPassiveStatesOnQueue()

        // Preferred path (macOS 14.2+): inspect per-process CoreAudio objects with zero TCC permissions.
        if let procObjs = fetchProcessObjectIDs() {
            let ownPID = getpid()
            for obj in procObjs where obj != AudioObjectID(kAudioObjectUnknown) {
                guard isProcessRunningOutput(obj) else { continue }
                let pid = queryProcessPID(obj) ?? 0
                if pid <= 0 || pid == ownPID {
                    continue
                }

                var bid = queryProcessBundleID(obj) ?? ""
                var procName = ""
                if pid > 0, let runningApp = NSRunningApplication(processIdentifier: pid) {
                    if bid.isEmpty {
                        bid = runningApp.bundleIdentifier ?? ""
                    }
                    procName = runningApp.localizedName
                        ?? runningApp.executableURL?.deletingPathExtension().lastPathComponent
                        ?? ""
                }
                if procName.isEmpty && pid > 0 {
                    procName = queryBSDProcessName(pid: pid)
                }

                if Self.isEligibleMusicProcess(
                    pid: pid,
                    ownPID: ownPID,
                    bundleID: bid,
                    processName: procName,
                    passiveStates: passiveStates
                ) {
                    return true
                }
            }
            return false
        }

        // Legacy fallback (macOS 11.0–14.1 without CoreAudio Process Objects):
        // 1. Honor explicit Playing state from Apple Music / Spotify notifications.
        if passiveStates.values.contains(true) {
            return true
        }
        // 2. If all known notification players explicitly reported Paused/Stopped or KeySoundEngine is active, veto.
        if KeySoundEngine.shared.isEngineRunning {
            return false
        }
        let anyDeviceRunning = deviceListenerBlocks.keys.contains { isDeviceRunning($0) }
        if !anyDeviceRunning {
            return false
        }
        if !passiveStates.isEmpty && passiveStates.values.allSatisfy({ $0 == false }) {
            return false
        }
        return true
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

    // MARK: - Low-Level CoreAudio Property Queries

    private func fetchOutputDeviceIDs() -> [AudioDeviceID] {
        var address = Self.devicesAddress
        var dataSize: UInt32 = 0
        let sizeStatus = AudioObjectGetPropertyDataSize(Self.systemObjectID, &address, 0, nil, &dataSize)
        guard sizeStatus == noErr, dataSize > 0 else { return [] }

        let count = Int(dataSize) / MemoryLayout<AudioDeviceID>.size
        guard count > 0 else { return [] }
        var deviceIDs = [AudioDeviceID](repeating: 0, count: count)
        let dataStatus = AudioObjectGetPropertyData(Self.systemObjectID, &address, 0, nil, &dataSize, &deviceIDs)
        guard dataStatus == noErr else { return [] }

        let actualCount = min(count, Int(dataSize) / MemoryLayout<AudioDeviceID>.size)
        return deviceIDs.prefix(actualCount).filter { hasOutputStreams($0) }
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

    /// Returns `nil` when CoreAudio Process Objects (`'prs#'`) are unsupported on the host OS,
    /// or the current array of `AudioObjectID` process handles on macOS 14.2+.
    private func fetchProcessObjectIDs() -> [AudioObjectID]? {
        var address = Self.processListAddress
        guard AudioObjectHasProperty(Self.systemObjectID, &address) else {
            return nil
        }
        var dataSize: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(Self.systemObjectID, &address, 0, nil, &dataSize) == noErr else {
            return nil
        }
        let stride = MemoryLayout<AudioObjectID>.size
        let count = Int(dataSize) / stride
        guard count > 0 else { return [] }

        var objects = [AudioObjectID](repeating: AudioObjectID(kAudioObjectUnknown), count: count)
        guard AudioObjectGetPropertyData(Self.systemObjectID, &address, 0, nil, &dataSize, &objects) == noErr else {
            return nil
        }
        let actualCount = min(count, Int(dataSize) / stride)
        return Array(objects.prefix(actualCount))
    }

    private func isProcessRunningOutput(_ procObj: AudioObjectID) -> Bool {
        var address = Self.processRunOutAddress
        guard AudioObjectHasProperty(procObj, &address) else { return false }
        var runOut: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        let status = AudioObjectGetPropertyData(procObj, &address, 0, nil, &size, &runOut)
        return status == noErr && runOut != 0
    }

    private func queryProcessPID(_ procObj: AudioObjectID) -> pid_t? {
        var address = AudioObjectPropertyAddress(
            mSelector: Self.selProcessPID,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: 0
        )
        guard AudioObjectHasProperty(procObj, &address) else { return nil }
        var pid: pid_t = 0
        var size = UInt32(MemoryLayout<pid_t>.size)
        guard AudioObjectGetPropertyData(procObj, &address, 0, nil, &size, &pid) == noErr else {
            return nil
        }
        return pid
    }

    private func queryProcessBundleID(_ procObj: AudioObjectID) -> String? {
        var address = AudioObjectPropertyAddress(
            mSelector: Self.selProcessBundleID,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: 0
        )
        guard AudioObjectHasProperty(procObj, &address) else { return nil }
        var cfBid: Unmanaged<CFString>? = nil
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        let status = withUnsafeMutablePointer(to: &cfBid) { ptr in
            AudioObjectGetPropertyData(procObj, &address, 0, nil, &size, ptr)
        }
        guard status == noErr, let retained = cfBid else { return nil }
        return retained.takeRetainedValue() as String
    }

    private func queryBSDProcessName(pid: pid_t) -> String {
        var buffer = [CChar](repeating: 0, count: 256)
        let length = proc_name(pid, &buffer, UInt32(buffer.count))
        guard length > 0 else { return "" }
        return String(cString: buffer)
    }
}
