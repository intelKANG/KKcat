import Foundation
import AppKit
import QuartzCore

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private enum RenderCadence: Equatable {
        case paused
        case idleSlow
        case active24
        case active30
        case active60

        var interval: TimeInterval? {
            switch self {
            case .paused:   return nil
            case .idleSlow: return 1.0 / 15.0 // 15 FPS quiet awake idle slow breathing & gentle tail sway
            case .active24: return 1.0 / 24.0 // 24 FPS cinema cadence for music vibing & distant cursor tracking
            case .active30: return 1.0 / 30.0 // 30 FPS eco-mode direct interaction
            case .active60: return 1.0 / 60.0 // 60 FPS silky-smooth direct interaction
            }
        }

        var tolerance: TimeInterval {
            switch self {
            case .paused:   return 0
            case .idleSlow: return 0.010      // Timer coalescing for ultra-low-power 15 FPS idle sway
            case .active24: return 0.005      // Timer coalescing for 24 FPS cinema music/gaze cadence
            case .active30: return 0.003
            case .active60: return 0.0015
            }
        }

        var rank: Int {
            switch self {
            case .paused:   return 0
            case .idleSlow: return 1
            case .active24: return 2
            case .active30: return 3
            case .active60: return 4
            }
        }
    }

    private var statusItem: NSStatusItem!
    private var overlayWindow: OverlayWindow!
    private var permissionGuideWindow: PermissionGuideWindow?
    private var hotkeyRecorderPanel: HotkeyRecorderPanel?
    private var renderTimer: Timer?
    private var currentCadence: RenderCadence = .paused
    private var lastFrameTime: CFTimeInterval = CACurrentMediaTime()
    private var lastRenderStepTime: CFTimeInterval = 0
    private var activeHoldUntil: CFTimeInterval = 0
    private var lastFullscreenCheckTime: CFTimeInterval = 0
    private var fullscreenTransitionWorkItem: DispatchWorkItem?
    private var workspaceObservers: [NSObjectProtocol] = []
    private var appObservers: [NSObjectProtocol] = []
    private var outsideClickMonitors: [Any] = []

    private var hiddenByFullscreen = false
    private var isSystemAsleep = false
    private var isScreenAsleep = false
    private var isSessionActive = true
    private var isPetVisible = true
    private var isHandingOverToNewerCopy = false

    private var currentAppVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.8.0"
    }

    private var isEnvironmentAsleep: Bool {
        isSystemAsleep || isScreenAsleep || !isSessionActive
    }

    private var preferredActiveCadence: RenderCadence {
        CatSettings.shared.highFrameRate ? .active60 : .active30
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        if resolveDuplicateRunningCopies() { return }

        if !CatSettings.shared.fullScreenOverlay {
            CatSettings.shared.fullScreenOverlay = true
        }
        CatSettings.shared.refreshSeasonalState()
        _ = CatSettings.shared.applyAnnualAutoChristmasOutfitIfNeeded()

        overlayWindow = OverlayWindow()
        overlayWindow.applyEffectiveOpacity(hiddenByFullscreen: hiddenByFullscreen)
        overlayWindow.orderFrontRegardless()

        let outsideClickMask: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        if let monitor = NSEvent.addGlobalMonitorForEvents(matching: outsideClickMask, handler: { [weak self] _ in
            guard let self else { return }
            if CatSettings.shared.isEditMode && !self.overlayWindow.frame.contains(NSEvent.mouseLocation) {
                self.overlayWindow.catView.dismissEditBoxIfNeeded()
            }
        }) {
            outsideClickMonitors.append(monitor)
        }
        if let localMonitor = NSEvent.addLocalMonitorForEvents(matching: outsideClickMask, handler: { [weak self] event in
            if let self,
               CatSettings.shared.isEditMode,
               event.window !== self.overlayWindow,
               !self.overlayWindow.frame.contains(NSEvent.mouseLocation) {
                self.overlayWindow.catView.dismissEditBoxIfNeeded()
            }
            return event
        }) {
            outsideClickMonitors.append(localMonitor)
        }

        let catView = overlayWindow.catView
        catView.onRequestPermission = { [weak self] in
            self?.openInputMonitoringSettings()
        }
        catView.onRightClickMenu = { [weak self] event in
            guard let self else { return }
            self.refreshChristmasSeasonIfNeeded()
            let menu = self.buildMenu(isContextMenu: true)
            NSMenu.popUpContextMenu(menu, with: event, for: self.overlayWindow.catView)
        }
        catView.onWakeActive = { [weak self] in
            self?.wakeRenderLoopIfNeeded(forceActive: true)
        }
        catView.onChristmasGiftChanged = { [weak self] in
            self?.handleChristmasGiftStateChanged()
        }

        setupWorkspaceObservers()

        // Wire dual-layer InputEngine -> DuoEngine & event-driven scheduler wakeup
        let engine = InputEngine.shared
        engine.onKeyDown = { [weak self] key in
            let work = { [weak self] in
                guard let self else { return }
                if self.isPetVisible && !self.isEnvironmentAsleep && !self.hiddenByFullscreen {
                    KeySoundEngine.shared.playKeyDown(key, profile: CatSettings.shared.keySoundProfile)
                }
                self.overlayWindow.catView.duoEngine.routeKeyDown(key)
                self.wakeRenderLoopIfNeeded(forceActive: true)
            }
            if Thread.isMainThread { work() } else { DispatchQueue.main.async(execute: work) }
        }
        engine.onKeyUp = { [weak self] key in
            let work = { [weak self] in
                guard let self else { return }
                if self.isPetVisible && !self.isEnvironmentAsleep && !self.hiddenByFullscreen {
                    KeySoundEngine.shared.playKeyUp(key, profile: CatSettings.shared.keySoundProfile)
                } else {
                    KeySoundEngine.shared.resetAllKeys()
                }
            }
            if Thread.isMainThread { work() } else { DispatchQueue.main.async(execute: work) }
        }
        engine.onMouseClick = { [weak self] button, isDown in
            let work = { [weak self] in
                guard let self else { return }
                self.overlayWindow.catView.duoEngine.routeMouseClick(button: button, isDown: isDown)
                self.wakeRenderLoopIfNeeded(forceActive: true)
            }
            if Thread.isMainThread { work() } else { DispatchQueue.main.async(execute: work) }
        }
        engine.onActivityWake = { [weak self] in
            let work: () -> Void = { [weak self] in
                self?.wakeRenderLoopIfNeeded(forceActive: false)
            }
            if Thread.isMainThread { work() } else { DispatchQueue.main.async(execute: work) }
        }
        engine.onPointingDeviceChanged = { [weak self] in
            let apply = { [weak self] in
                guard let self else { return }
                self.overlayWindow.catView.needsDisplay = true
                self.wakeRenderLoopIfNeeded(forceActive: true)
            }
            if Thread.isMainThread { apply() } else { DispatchQueue.main.async(execute: apply) }
        }
        engine.onStatusChanged = { [weak self] newStatus in
            let apply = { [weak self] in
                guard let self else { return }
                if !newStatus.needsAttention && !InputEngine.shared.status.needsAttention {
                    InputEngine.shared.isPermissionGuideVisible = false
                    self.permissionGuideWindow?.dismissOnAuthorized()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
                        if !InputEngine.shared.status.needsAttention {
                            self?.permissionGuideWindow = nil
                        }
                    }
                }
                self.overlayWindow.catView.needsDisplay = true
                self.wakeRenderLoopIfNeeded(forceActive: true)
            }
            if Thread.isMainThread { apply() } else { DispatchQueue.main.async(execute: apply) }
        }
        engine.start()

        let musicDetector = MusicDetector.shared
        musicDetector.onMusicStateChanged = { [weak self] _ in
            self?.wakeRenderLoopIfNeeded(forceActive: true)
        }
        musicDetector.start()

        setupStatusItem()
        HotkeyManager.shared.onToggleVisibility = { [weak self] in
            self?.toggleVisibility()
        }
        HotkeyManager.shared.register()
        if isAutoStartEnabled() {
            // Migrate legacy LaunchAgent if present and keep app path updated
            _ = setAutoStartEnabled(true)
        }

        if CatSettings.shared.autoHideFullscreen {
            refreshFullscreenAutoHide(now: CACurrentMediaTime(), wakeOnUnhide: false)
        }
        lastFrameTime = CACurrentMediaTime()
        wakeRenderLoopIfNeeded(forceActive: true)
        UpdateManager.shared.scheduleAutomaticCheckIfNeeded()

        let autoPromptKey = "kkPaw.AutoPromptListenEventOnce"
        let legacyAutoPromptKey = "KKcat.AutoPromptListenEventOnce"
        var willOpenPermissionGuide = false
        if UserDefaults.standard.bool(forKey: autoPromptKey) || UserDefaults.standard.bool(forKey: legacyAutoPromptKey) {
            UserDefaults.standard.removeObject(forKey: autoPromptKey)
            UserDefaults.standard.removeObject(forKey: legacyAutoPromptKey)
            if InputEngine.shared.status == .needsPermission {
                willOpenPermissionGuide = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
                    self?.showPermissionSettingsWithDragGuide()
                }
            }
        }

        if !CatSettings.shared.hasShownWelcomeGuide {
            let delay: TimeInterval = willOpenPermissionGuide ? 0.95 : 0.60
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self, !CatSettings.shared.hasShownWelcomeGuide else { return }
                self.presentWelcomeGuide()
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        for monitor in outsideClickMonitors {
            NSEvent.removeMonitor(monitor)
        }
        outsideClickMonitors.removeAll()
        if isHandingOverToNewerCopy { return }
        fullscreenTransitionWorkItem?.cancel()
        KeySoundEngine.shared.resetAllKeys()
        KeySoundEngine.shared.stopAll()
        applyCadence(.paused)
        let wsCenter = NSWorkspace.shared.notificationCenter
        for obs in workspaceObservers {
            wsCenter.removeObserver(obs)
        }
        workspaceObservers.removeAll()
        let defaultCenter = NotificationCenter.default
        for obs in appObservers {
            defaultCenter.removeObserver(obs)
        }
        appObservers.removeAll()
        MusicDetector.shared.stop()
        HotkeyManager.shared.unregister()
        InputEngine.shared.flushStats()
        InputEngine.shared.stop()
    }

    // MARK: - Single Instance Guard (newest copy wins)

    private func resolveDuplicateRunningCopies() -> Bool {
        guard let bundleID = Bundle.main.bundleIdentifier else { return false }
        let myPID = ProcessInfo.processInfo.processIdentifier
        let myURL = Bundle.main.bundleURL.standardizedFileURL
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .filter { $0.processIdentifier != myPID }
        if others.isEmpty { return false }

        for other in others {
            guard let otherURL = other.bundleURL?.standardizedFileURL, otherURL != myURL,
                  let otherVersion = Self.shortVersion(ofAppAt: otherURL) else { continue }
            if isVersion(otherVersion, newerThan: currentAppVersion) {
                isHandingOverToNewerCopy = true
                _ = other.activate(options: [])
                NSApp.terminate(nil)
                return true
            }
        }
        for other in others {
            if !other.terminate() { _ = other.forceTerminate() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                if !other.isTerminated { _ = other.forceTerminate() }
            }
        }
        return false
    }

    private static func shortVersion(ofAppAt url: URL) -> String? {
        let plistURL = url.appendingPathComponent("Contents/Info.plist")
        guard let dict = NSDictionary(contentsOf: plistURL) as? [String: Any] else { return nil }
        return dict["CFBundleShortVersionString"] as? String
    }

    private func isVersion(_ lhs: String, newerThan rhs: String) -> Bool {
        func parse(_ v: String) -> [Int] {
            let trimmed = v.trimmingCharacters(in: CharacterSet(charactersIn: "vV "))
            return trimmed.split(separator: ".").map { Int($0.prefix(while: { $0.isNumber })) ?? 0 }
        }
        let a = parse(lhs)
        let b = parse(rhs)
        let count = max(a.count, b.count)
        for i in 0..<count {
            let va = i < a.count ? a[i] : 0
            let vb = i < b.count ? b[i] : 0
            if va != vb { return va > vb }
        }
        return false
    }

    // MARK: - Workspace Sleep / Space / Screen Observers

    private func setupWorkspaceObservers() {
        let wsCenter = NSWorkspace.shared.notificationCenter

        workspaceObservers.append(
            wsCenter.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
                guard let self else { return }
                self.isSystemAsleep = true
                KeySoundEngine.shared.resetAllKeys()
                KeySoundEngine.shared.stopAll()
                self.applyCadence(.paused)
            }
        )
        workspaceObservers.append(
            wsCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
                guard let self else { return }
                self.isSystemAsleep = false
                self.refreshChristmasSeasonIfNeeded()
                self.lastFrameTime = CACurrentMediaTime()
                self.wakeRenderLoopIfNeeded(forceActive: true)
            }
        )
        workspaceObservers.append(
            wsCenter.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
                guard let self else { return }
                self.isScreenAsleep = true
                KeySoundEngine.shared.resetAllKeys()
                KeySoundEngine.shared.stopAll()
                self.applyCadence(.paused)
            }
        )
        workspaceObservers.append(
            wsCenter.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in
                guard let self else { return }
                self.isScreenAsleep = false
                self.lastFrameTime = CACurrentMediaTime()
                self.wakeRenderLoopIfNeeded(forceActive: true)
            }
        )
        workspaceObservers.append(
            wsCenter.addObserver(forName: NSWorkspace.sessionDidResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
                guard let self else { return }
                self.isSessionActive = false
                KeySoundEngine.shared.resetAllKeys()
                KeySoundEngine.shared.stopAll()
                self.applyCadence(.paused)
            }
        )
        workspaceObservers.append(
            wsCenter.addObserver(forName: NSWorkspace.sessionDidBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
                guard let self else { return }
                self.isSessionActive = true
                self.lastFrameTime = CACurrentMediaTime()
                self.wakeRenderLoopIfNeeded(forceActive: true)
            }
        )
        workspaceObservers.append(
            wsCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] _ in
                self?.handleWorkspaceAppOrSpaceChanged()
            }
        )
        workspaceObservers.append(
            wsCenter.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
                self?.handleWorkspaceAppOrSpaceChanged()
            }
        )

        appObservers.append(
            NotificationCenter.default.addObserver(
                forName: NSApplication.didChangeScreenParametersNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                self?.handleScreenParametersChanged()
            }
        )
        appObservers.append(
            NotificationCenter.default.addObserver(
                forName: .NSCalendarDayChanged,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                self?.refreshChristmasSeasonIfNeeded()
            }
        )
        appObservers.append(
            NotificationCenter.default.addObserver(
                forName: .NSSystemClockDidChange,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                self?.refreshChristmasSeasonIfNeeded()
            }
        )
        appObservers.append(
            NotificationCenter.default.addObserver(
                forName: .NSSystemTimeZoneDidChange,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                self?.refreshChristmasSeasonIfNeeded()
            }
        )
    }

    private func refreshChristmasSeasonIfNeeded(forceIconRefresh: Bool = false) {
        let settings = CatSettings.shared
        let wasActive = settings.effectiveChristmasActive
        let calendarChanged = settings.refreshSeasonalState()
        let autoDressed = settings.applyAnnualAutoChristmasOutfitIfNeeded()
        if autoDressed {
            syncAssignedWardrobeToPhysics()
        }
        let isActive = settings.effectiveChristmasActive
        let activeChanged = (wasActive != isActive)

        if !isActive && (activeChanged || forceIconRefresh) {
            ChristmasStageController.shared.resetAllEphemeralState()
        }

        if activeChanged || calendarChanged || autoDressed || forceIconRefresh {
            statusItem?.button?.image = makeMenuBarCatIcon()
            overlayWindow?.catView.invalidateCachedLayerPoses()
            overlayWindow?.catView.needsDisplay = true
            if isActive {
                wakeRenderLoopIfNeeded(forceActive: autoDressed)
            }
        }
    }

    private func syncAssignedWardrobeToPhysics() {
        guard let win = overlayWindow else { return }
        let settings = CatSettings.shared
        let duo = win.catView.duoEngine
        duo.leftPhysics.assignedHat = settings.hat
        duo.leftPhysics.assignedAccessory = settings.accessory
        duo.rightPhysics.assignedHat = settings.partnerHat
        duo.rightPhysics.assignedAccessory = settings.partnerAccessory
    }

    private func handleChristmasGiftStateChanged() {
        statusItem?.menu?.update()
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    private func handleScreenParametersChanged() {
        overlayWindow.clampToVisibleScreens()
        if CatSettings.shared.autoHideFullscreen {
            refreshFullscreenAutoHide(now: CACurrentMediaTime(), wakeOnUnhide: false)
        }
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    private func handleWorkspaceAppOrSpaceChanged() {
        KeySoundEngine.shared.resetAllKeys()
        guard CatSettings.shared.autoHideFullscreen else { return }
        refreshFullscreenAutoHide(now: CACurrentMediaTime())
        fullscreenTransitionWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, CatSettings.shared.autoHideFullscreen else { return }
            self.refreshFullscreenAutoHide(now: CACurrentMediaTime())
        }
        fullscreenTransitionWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55, execute: work)
    }

    private func refreshFullscreenAutoHide(now: CFTimeInterval, wakeOnUnhide: Bool = true) {
        lastFullscreenCheckTime = now
        let settings = CatSettings.shared
        if settings.autoHideFullscreen {
            let targetScreen = overlayWindow.screen ?? NSScreen.main
            let fs = Self.isOtherAppFullscreen(on: targetScreen)
            if fs != hiddenByFullscreen {
                hiddenByFullscreen = fs
                overlayWindow.applyEffectiveOpacity(hiddenByFullscreen: hiddenByFullscreen)
                if fs {
                    overlayWindow.ignoresMouseEvents = true
                    KeySoundEngine.shared.resetAllKeys()
                    KeySoundEngine.shared.stopAll()
                    applyCadence(.paused)
                } else {
                    lastFrameTime = now
                    overlayWindow.catView.needsDisplay = true
                    overlayWindow.catView.updateHoverAndClickThrough()
                    if wakeOnUnhide {
                        wakeRenderLoopIfNeeded(forceActive: true)
                    }
                }
            }
        } else if hiddenByFullscreen {
            hiddenByFullscreen = false
            overlayWindow.applyEffectiveOpacity(hiddenByFullscreen: false)
            lastFrameTime = now
            overlayWindow.catView.needsDisplay = true
            overlayWindow.catView.updateHoverAndClickThrough()
            if wakeOnUnhide {
                wakeRenderLoopIfNeeded(forceActive: true)
            }
        }
    }

    // MARK: - Event-Driven Multi-Tier Render Scheduler

    private func applyCadence(_ next: RenderCadence) {
        guard next != currentCadence else { return }
        renderTimer?.invalidate()
        renderTimer = nil
        currentCadence = next

        if next == .paused {
            syncPurrAudio()
        }

        guard let interval = next.interval else { return }
        lastFrameTime = CACurrentMediaTime()
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            self?.renderTick()
        }
        timer.tolerance = next.tolerance
        RunLoop.main.add(timer, forMode: .common)
        renderTimer = timer
    }

    private func wakeRenderLoopIfNeeded(forceActive: Bool = false) {
        let now = CACurrentMediaTime()

        // If hidden by fullscreen and user pressed Esc/clicked in-place, re-verify fullscreen state
        if hiddenByFullscreen && CatSettings.shared.autoHideFullscreen && (now - lastFullscreenCheckTime >= 1.0) {
            refreshFullscreenAutoHide(now: now, wakeOnUnhide: false)
        }

        guard isPetVisible, !isEnvironmentAsleep, !hiddenByFullscreen else {
            applyCadence(.paused)
            return
        }

        let input = InputEngine.shared
        let lastDirectInput = max(input.lastKeyActivityTime, input.lastMouseClickTime)
        let hasDirectInput = (now - lastDirectInput) < 0.65
            || !input.activeKeys.isEmpty
            || input.leftMouseDown || input.rightMouseDown || input.middleMouseDown || input.otherMouseDown
        let mouseNearPet = overlayWindow.frame.insetBy(dx: -40, dy: -40).contains(NSEvent.mouseLocation)
        let mouseFast = hypot(input.mouseVelocity.dx, input.mouseVelocity.dy) > 1500

        let duo = overlayWindow.catView.duoEngine
        let accessoryJiggling = duo.leftPhysics.accessoryJigglePhase > 0.01
            || (CatSettings.shared.duoMode && duo.rightPhysics.accessoryJigglePhase > 0.01)

        let wasPaused = (currentCadence == .paused)
        let wasIdleSlow = (currentCadence == .idleSlow)
        let mouseRecentlyMoved = (now - input.lastMouseMoveTime) < 0.45
        let needsFast = forceActive || hasDirectInput || mouseNearPet || mouseFast || accessoryJiggling
        let shouldPromote = needsFast || wasPaused || wasIdleSlow || mouseRecentlyMoved

        guard shouldPromote else {
            return
        }

        let target: RenderCadence
        if accessoryJiggling {
            activeHoldUntil = max(activeHoldUntil, now + 0.50)
            target = .active60
        } else if needsFast {
            activeHoldUntil = max(activeHoldUntil, now + 0.50)
            target = preferredActiveCadence
        } else {
            target = .active24
        }

        let prevFrameTime = lastFrameTime
        if target.rank > currentCadence.rank {
            applyCadence(target)
        }

        // Render an immediate zero-latency frame when waking from .paused or .idleSlow
        if (wasPaused || wasIdleSlow || forceActive) && (now - lastRenderStepTime >= 0.006) {
            lastFrameTime = wasPaused ? (now - (1.0 / 60.0)) : max(now - (1.0 / 30.0), prevFrameTime)
            renderTick()
        }
    }

    private func renderTick() {
        let now = CACurrentMediaTime()

        guard isPetVisible, !isEnvironmentAsleep else {
            applyCadence(.paused)
            return
        }

        // Lightweight 3.0s fallback check ONLY when Fullscreen Auto-Hide is explicitly enabled
        if CatSettings.shared.autoHideFullscreen && (now - lastFullscreenCheckTime >= 3.0) {
            refreshFullscreenAutoHide(now: now, wakeOnUnhide: false)
        }
        if hiddenByFullscreen {
            applyCadence(.paused)
            return
        }

        let totalDt = max(0, min(CGFloat(now - lastFrameTime), 0.25))
        lastFrameTime = now
        lastRenderStepTime = now

        let view = overlayWindow.catView
        let duo = view.duoEngine
        let physics = duo.leftPhysics
        let partner = duo.rightPhysics
        let isDuo = CatSettings.shared.duoMode
        let windowFrame = overlayWindow.frame
        let wasBlinking = physics.isBlinking || (isDuo && partner.isBlinking)
        let wasYawning = physics.isYawning || (isDuo && partner.isYawning)

        // Single-step up to 50ms so 24 FPS (~41.7ms + tolerance) runs 1 physics step per frame;
        // split larger intervals (e.g. 15 FPS = 66.7ms) into equal <= 40ms sub-steps for accurate real-time sleep/breathing.
        if totalDt <= 0.050 {
            duo.step(dt: max(totalDt, 1.0 / 240.0), windowFrameInScreen: windowFrame)
        } else {
            let steps = max(2, Int(ceil(totalDt / 0.040)))
            let chunk = totalDt / CGFloat(steps)
            for _ in 0..<steps {
                duo.step(dt: chunk, windowFrameInScreen: windowFrame)
            }
        }

        syncPurrAudio()

        view.updateHoverAndClickThrough()

        if view.poseNeedsDisplay() {
            view.needsDisplay = true
        }

        let nextCadence = computeDesiredCadence(now: now, wasBlinking: wasBlinking, wasYawning: wasYawning)
        applyCadence(nextCadence)
    }

    private static func calmPurrIntensity(for p: CatPhysics) -> CGFloat {
        let anger = p.angerIntensity.value + p.duoAngerBoost
        let dizzy = max(p.dizzyIntensity.value, p.scruffDizzyIntensity.value)
        if anger > 0.05 || dizzy > 0.05 || p.scruffDrag.value > 0.05 {
            return 0
        }
        let pet = min(1.0, max(p.petHeadIntensity, p.petBodyIntensity * 0.85))
        let sleep: CGFloat
        if p.sleepiness > 0.85 {
            sleep = min(1.0, (p.sleepiness - 0.85) / 0.15) * 0.78
        } else {
            sleep = 0
        }
        return min(1.0, max(pet, sleep))
    }

    private func syncPurrAudio() {
        guard let win = overlayWindow else { return }
        guard isPetVisible, !isEnvironmentAsleep, !hiddenByFullscreen else {
            KeySoundEngine.shared.updatePurr(enabled: false, intensity: 0)
            return
        }
        let settings = CatSettings.shared
        let duo = win.catView.duoEngine
        let leftPurr = Self.calmPurrIntensity(for: duo.leftPhysics)
        let purr = settings.duoMode
            ? max(leftPurr, Self.calmPurrIntensity(for: duo.rightPhysics))
            : leftPurr
        KeySoundEngine.shared.updatePurr(enabled: settings.purrSoundEnabled, intensity: Float(purr))
    }

    private func computeDesiredCadence(now: CFTimeInterval, wasBlinking: Bool, wasYawning: Bool) -> RenderCadence {
        let settings = CatSettings.shared
        if !isPetVisible || isEnvironmentAsleep || hiddenByFullscreen {
            return .paused
        }

        let view = overlayWindow.catView
        let duo = view.duoEngine
        let physics = duo.leftPhysics
        let partner = duo.rightPhysics
        let input = InputEngine.shared

        let accessoryJiggling = physics.accessoryJigglePhase > 0.01
            || (settings.duoMode && partner.accessoryJigglePhase > 0.01)

        if duo.isDeeplySettled && !duo.isMusicVibing && !accessoryJiggling && !settings.isEditMode && !view.isDraggingOrResizing && now >= activeHoldUntil {
            return .paused
        }

        let lastDirectInput = max(input.lastKeyActivityTime, input.lastMouseClickTime)
        let mouseMoving = (now - input.lastMouseMoveTime) < 0.45
        let mouseNearPet = mouseMoving && overlayWindow.frame.insetBy(dx: -40, dy: -40).contains(NSEvent.mouseLocation)

        let partnerActive = settings.duoMode && (
            !partner.sparkles.isEmpty
            || partner.petHeadIntensity > 0.02 || partner.petBodyIntensity > 0.02
            || partner.huntIntensity.value > 0.02 || partner.scruffDrag.value > 0.02
            || partner.angerIntensity.value > 0.02 || partner.dizzyIntensity.value > 0.02
            || partner.scruffDizzyIntensity.value > 0.02
            || partner.bellyUpBlend > 0.01 || partner.snackCheekPuff > 0.01
            || partner.accessoryJigglePhase > 0.01
            || abs(partner.lieIntensity.value - partner.lieIntensity.target) > 0.04
            || partner.isYawning
            || (partner.sleepiness < 0.95 && partner.isBlinking)
        )

        if accessoryJiggling {
            return .active60
        }

        let christmasStage = ChristmasStageController.shared
        let christmasBurstActive = settings.effectiveChristmasActive && (
            christmasStage.giftPhase == .unwrappedBurst
            || !christmasStage.giftConfetti.isEmpty
            || christmasStage.keepsakeBounceTimer > 0
        )

        let isFastActive = now < activeHoldUntil
            || (now - lastDirectInput) < 0.65
            || mouseNearPet
            || !input.activeKeys.isEmpty
            || input.leftMouseDown || input.rightMouseDown || input.middleMouseDown || input.otherMouseDown
            || view.isDraggingOrResizing
            || duo.isInteractionActive
            || duo.isAnySoloPlaying
            || partnerActive
            || christmasBurstActive
            || physics.isMarqueeAnimating
            || !physics.keyGlow.isEmpty || !physics.floatingKeycaps.isEmpty || !physics.sparkles.isEmpty
            || physics.petHeadIntensity > 0.02 || physics.petBodyIntensity > 0.02
            || physics.huntIntensity.value > 0.02 || physics.scruffDrag.value > 0.02
            || physics.angerIntensity.value > 0.02 || physics.dizzyIntensity.value > 0.02
            || physics.scruffDizzyIntensity.value > 0.02
            || physics.bellyUpBlend > 0.01 || physics.snackCheekPuff > 0.01
            || abs(physics.lieIntensity.value - physics.lieIntensity.target) > 0.04
            || wasYawning || physics.isYawning
            || (physics.sleepiness < 0.95 && (wasBlinking || physics.isBlinking))

        if isFastActive {
            return preferredActiveCadence
        }

        // Music vibing, distant cursor tracking, and active Christmas sky/star/gift moments run at 24 FPS;
        // quiet awake idle (including calm snowfall/garland) runs at .idleSlow (15 FPS);
        // deep sleep drops to .paused (0 Hz).
        let christmasHighlight = settings.effectiveChristmasActive && (
            christmasStage.activeSkyTargetInCanvas != nil
            || christmasStage.starCelebrateTimer > 0
            || christmasStage.giftPhase == .waitingUnopened
            || christmasStage.giftPhase == .pouncedOnce
            || christmasStage.giftBannerTimer > 0
        )
        if duo.isMusicVibing || mouseMoving || christmasHighlight {
            return .active24
        }

        return .idleSlow
    }

    // MARK: - Menu Bar Icon & Menus

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = makeMenuBarCatIcon()
            button.toolTip = "kkPaw"
        }
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        refreshChristmasSeasonIfNeeded()
        menu.removeAllItems()
        for item in buildMenu(isContextMenu: false).items {
            item.menu?.removeItem(item)
            menu.addItem(item)
        }
    }

    private func makeSectionHeader(_ title: String) -> NSMenuItem {
        if #available(macOS 14.0, *) {
            return NSMenuItem.sectionHeader(title: title)
        } else {
            let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            item.isEnabled = false
            item.attributedTitle = NSAttributedString(
                string: title,
                attributes: [
                    .font: NSFont.systemFont(ofSize: 11, weight: .semibold),
                    .foregroundColor: NSColor.secondaryLabelColor
                ]
            )
            return item
        }
    }

    private func populateWardrobeSections(into menu: NSMenu, isPartner: Bool) {
        let settings = CatSettings.shared
        let selectedHat = isPartner ? settings.partnerHat : settings.hat
        let selectedAccessory = isPartner ? settings.partnerAccessory : settings.accessory
        let hatAction = isPartner ? #selector(selectPartnerHat(_:)) : #selector(selectHat(_:))
        let accAction = isPartner ? #selector(selectPartnerAccessory(_:)) : #selector(selectAccessory(_:))
        let clearAction = isPartner ? #selector(clearPartnerAccessories) : #selector(clearPrimaryAccessories)

        menu.autoenablesItems = false

        menu.addItem(makeSectionHeader(L10n.hatsMenu))
        for hat in CatHat.allCases {
            let item = NSMenuItem(
                title: L10n.hatName(hat),
                action: hatAction,
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = hat.rawValue
            item.state = (selectedHat == hat) ? .on : .off
            menu.addItem(item)
            if hat == .none {
                menu.addItem(.separator())
            }
        }

        menu.addItem(.separator())
        menu.addItem(makeSectionHeader(L10n.neckwearMenu))
        for accessory in CatAccessory.allCases {
            let item = NSMenuItem(
                title: L10n.accessoryName(accessory),
                action: accAction,
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = accessory.rawValue
            item.state = (selectedAccessory == accessory) ? .on : .off
            menu.addItem(item)
            if accessory == .none {
                menu.addItem(.separator())
            }
        }

        menu.addItem(.separator())
        let clearItem = NSMenuItem(
            title: L10n.clearAccessories,
            action: clearAction,
            keyEquivalent: ""
        )
        clearItem.target = self
        clearItem.isEnabled = (selectedHat != .none || selectedAccessory != .none)
        menu.addItem(clearItem)
    }

    private func buildMenu(isContextMenu: Bool) -> NSMenu {
        let menu = NSMenu()
        let engine = InputEngine.shared
        engine.rolloverDayIfNeeded()
        let status = engine.status
        let settings = CatSettings.shared

        let featuredCoats: [CatCoatTheme] = [
            .silverShaded,
            .silverWuhua,
            .tabbyMittens,
            .tabbyNaonao,
            .exoticMimi,
            .chinchillaYige,
            .munchkinDobby,
            .goldenDatou,
            .ragdollTagore
        ]
        let classicCoats: [CatCoatTheme] = [.classicBlack, .siamese, .shorthair, .orangeWhite]

        func populateCoatItems(into targetMenu: NSMenu, selected: CatCoatTheme, action: Selector) {
            for coat in featuredCoats {
                let item = NSMenuItem(title: L10n.buddyName(coat), action: action, keyEquivalent: "")
                item.target = self
                item.representedObject = coat.rawValue
                item.state = (selected == coat) ? .on : .off
                targetMenu.addItem(item)
            }
            targetMenu.addItem(.separator())
            for coat in classicCoats {
                let item = NSMenuItem(title: L10n.buddyName(coat), action: action, keyEquivalent: "")
                item.target = self
                item.representedObject = coat.rawValue
                item.state = (selected == coat) ? .on : .off
                targetMenu.addItem(item)
            }
        }

        let roleEyes: [EyeColorTheme] = [
            .emeraldSilver,
            .wuhuaEmerald,
            .oliveMeadow,
            .naonaoJadeGreen,
            .mimiCopperAmber,
            .yigeEmerald,
            .dobbySeafoam,
            .datouLakeGreen,
            .tagoreOceanBlue,
            .neonChartreuse,
            .siameseBlue
        ]
        let generalEyes: [EyeColorTheme] = [.warmAmber, .iceCyan, .referenceHazel]

        func populateEyeItems(into targetMenu: NSMenu, selected: EyeColorTheme, action: Selector) {
            for eye in roleEyes {
                let item = NSMenuItem(title: L10n.eyeName(eye), action: action, keyEquivalent: "")
                item.target = self
                item.representedObject = eye.rawValue
                item.state = (selected == eye) ? .on : .off
                targetMenu.addItem(item)
            }
            targetMenu.addItem(.separator())
            for eye in generalEyes {
                let item = NSMenuItem(title: L10n.eyeName(eye), action: action, keyEquivalent: "")
                item.target = self
                item.representedObject = eye.rawValue
                item.state = (selected == eye) ? .on : .off
                targetMenu.addItem(item)
            }
        }

        func makeBuddyParent(isPartner: Bool) -> NSMenuItem {
            let buddyMenu = NSMenu()
            let coat = isPartner ? settings.partnerCoatTheme : settings.coatTheme
            let eye = isPartner ? settings.partnerEyeTheme : settings.eyeTheme
            let coatAction = isPartner ? #selector(selectPartnerCoatTheme(_:)) : #selector(selectCoatTheme(_:))
            let eyeAction = isPartner ? #selector(selectPartnerEyeTheme(_:)) : #selector(selectEyeTheme(_:))

            let switchMenu = NSMenu()
            populateCoatItems(into: switchMenu, selected: coat, action: coatAction)
            let switchParent = NSMenuItem(title: L10n.switchCompanionMenu, action: nil, keyEquivalent: "")
            switchParent.submenu = switchMenu
            buddyMenu.addItem(switchParent)

            let eyeMenu = NSMenu()
            populateEyeItems(into: eyeMenu, selected: eye, action: eyeAction)
            let eyeParent = NSMenuItem(title: L10n.eyeColor, action: nil, keyEquivalent: "")
            eyeParent.submenu = eyeMenu
            buddyMenu.addItem(eyeParent)

            buddyMenu.addItem(.separator())
            populateWardrobeSections(into: buddyMenu, isPartner: isPartner)

            let title = isPartner
                ? L10n.rightBuddy(L10n.compactBuddyName(coat))
                : L10n.leftBuddy(L10n.compactBuddyName(coat))
            let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            parent.submenu = buddyMenu
            return parent
        }

        // MARK: Solo vs Duo Primary Submenus (Flat <= 3 levels; Wardrobe == 2 levels)
        var soloCompanionsParent: NSMenuItem?
        var soloWardrobeParent: NSMenuItem?
        var duoSettingsParent: NSMenuItem?
        var duoLeftBuddyParent: NSMenuItem?
        var duoRightBuddyParent: NSMenuItem?

        if !settings.duoMode {
            let companionsMenu = NSMenu()
            let duoToggleItem = NSMenuItem(title: L10n.duoMode, action: #selector(toggleDuoMode), keyEquivalent: "")
            duoToggleItem.target = self
            duoToggleItem.state = .off
            companionsMenu.addItem(duoToggleItem)
            companionsMenu.addItem(.separator())
            populateCoatItems(into: companionsMenu, selected: settings.coatTheme, action: #selector(selectCoatTheme(_:)))
            companionsMenu.addItem(.separator())

            let eyeMenu = NSMenu()
            populateEyeItems(into: eyeMenu, selected: settings.eyeTheme, action: #selector(selectEyeTheme(_:)))
            let eyeParent = NSMenuItem(title: L10n.eyeColor, action: nil, keyEquivalent: "")
            eyeParent.submenu = eyeMenu
            companionsMenu.addItem(eyeParent)

            let cParent = NSMenuItem(title: L10n.companions, action: nil, keyEquivalent: "")
            cParent.submenu = companionsMenu
            soloCompanionsParent = cParent

            let wardrobeMenu = NSMenu()
            populateWardrobeSections(into: wardrobeMenu, isPartner: false)
            let wParent = NSMenuItem(title: L10n.wardrobeMenu, action: nil, keyEquivalent: "")
            wParent.submenu = wardrobeMenu
            soloWardrobeParent = wParent
        } else {
            let duoMenu = NSMenu()
            let duoToggleItem = NSMenuItem(title: L10n.duoMode, action: #selector(toggleDuoMode), keyEquivalent: "")
            duoToggleItem.target = self
            duoToggleItem.state = .on
            duoMenu.addItem(duoToggleItem)

            let swapItem = NSMenuItem(title: L10n.swapSides, action: #selector(swapDuoSides), keyEquivalent: "")
            swapItem.target = self
            duoMenu.addItem(swapItem)

            let interactItem = NSMenuItem(title: L10n.playTogether, action: #selector(triggerDuoInteractionNow), keyEquivalent: "")
            interactItem.target = self
            duoMenu.addItem(interactItem)

            duoMenu.addItem(.separator())
            duoMenu.addItem(makeSectionHeader(L10n.duoSpacing))
            let spacingOptions: [DuoSpacing] = [.cozy, .balanced, .roomy]
            for option in spacingOptions {
                let item = NSMenuItem(
                    title: L10n.duoSpacingOption(option),
                    action: #selector(selectDuoSpacing(_:)),
                    keyEquivalent: ""
                )
                item.target = self
                item.representedObject = option.rawValue
                item.state = (settings.duoSpacing == option) ? .on : .off
                duoMenu.addItem(item)
            }

            duoMenu.addItem(.separator())
            duoMenu.addItem(makeSectionHeader(L10n.activity))
            let freqOptions: [DuoActivityFrequency] = [.quiet, .normal, .lively]
            for freq in freqOptions {
                let item = NSMenuItem(
                    title: L10n.duoFrequency(freq),
                    action: #selector(selectDuoFrequency(_:)),
                    keyEquivalent: ""
                )
                item.target = self
                item.representedObject = freq.rawValue
                item.state = (settings.duoFrequency == freq) ? .on : .off
                duoMenu.addItem(item)
            }

            let dParent = NSMenuItem(title: L10n.duoSettingsMenu, action: nil, keyEquivalent: "")
            dParent.submenu = duoMenu
            duoSettingsParent = dParent

            duoLeftBuddyParent = makeBuddyParent(isPartner: false)
            duoRightBuddyParent = makeBuddyParent(isPartner: true)
        }

        // MARK: Shared Submenu — Desk & Sound (Flat 2–3 levels)
        let deskAndSoundMenu = NSMenu()
        deskAndSoundMenu.addItem(makeSectionHeader(L10n.keyboard))
        for theme in KeyboardTheme.allCases {
            let item = NSMenuItem(
                title: L10n.keyboardTheme(theme),
                action: #selector(selectKeyboardTheme(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = theme.rawValue
            item.state = (settings.keyboardTheme == theme) ? .on : .off
            deskAndSoundMenu.addItem(item)
        }

        deskAndSoundMenu.addItem(.separator())
        deskAndSoundMenu.addItem(makeSectionHeader(L10n.pointerDeviceHeader))
        for mode in PointerPadMode.allCases {
            let item = NSMenuItem(
                title: L10n.pointerPadName(mode),
                action: #selector(selectPointerPadMode(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = mode.rawValue
            item.state = (settings.pointerPadMode == mode) ? .on : .off
            deskAndSoundMenu.addItem(item)
        }

        deskAndSoundMenu.addItem(.separator())
        deskAndSoundMenu.addItem(makeSectionHeader(L10n.typingSoundSectionHeader))
        for profile in KeySoundProfile.allCases {
            let item = NSMenuItem(
                title: L10n.keySoundName(profile),
                action: #selector(selectKeySoundProfile(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = profile.rawValue
            item.state = (settings.keySoundProfile == profile) ? .on : .off
            deskAndSoundMenu.addItem(item)
        }

        deskAndSoundMenu.addItem(.separator())
        deskAndSoundMenu.addItem(makeSectionHeader(L10n.catPurrSectionHeader))
        let purrItem = NSMenuItem(
            title: L10n.catPurrSound,
            action: #selector(togglePurrSound),
            keyEquivalent: ""
        )
        purrItem.target = self
        purrItem.state = settings.purrSoundEnabled ? .on : .off
        deskAndSoundMenu.addItem(purrItem)

        deskAndSoundMenu.addItem(.separator())

        let legendsItem = NSMenuItem(title: L10n.keycapLegends, action: #selector(toggleKeyLegends), keyEquivalent: "")
        legendsItem.target = self
        legendsItem.state = settings.showKeyLegends ? .on : .off
        deskAndSoundMenu.addItem(legendsItem)

        let badgesItem = NSMenuItem(title: L10n.keyBadges, action: #selector(toggleKeyBadges), keyEquivalent: "")
        badgesItem.target = self
        badgesItem.state = settings.showKeyBadges ? .on : .off
        deskAndSoundMenu.addItem(badgesItem)

        let headphonesItem = NSMenuItem(title: L10n.musicHeadphones, action: #selector(toggleMusicHeadphones), keyEquivalent: "")
        headphonesItem.target = self
        headphonesItem.state = settings.musicHeadphones ? .on : .off
        deskAndSoundMenu.addItem(headphonesItem)

        let marqueeMenu = NSMenu()
        let marqueeOffItem = NSMenuItem(title: L10n.off, action: #selector(disableKeyboardMarquee), keyEquivalent: "")
        marqueeOffItem.target = self
        marqueeOffItem.state = !settings.keyboardMarquee ? .on : .off
        marqueeMenu.addItem(marqueeOffItem)
        marqueeMenu.addItem(.separator())

        let marqueeOptions: [KeyboardMarqueeMode] = [.sweep, .loop, .ripple, .all]
        for mode in marqueeOptions {
            let item = NSMenuItem(
                title: L10n.marqueeMode(mode),
                action: #selector(selectKeyboardMarqueeMode(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = mode.rawValue
            item.state = (settings.keyboardMarquee && settings.marqueeMode == mode) ? .on : .off
            marqueeMenu.addItem(item)
        }
        let marqueeParent = NSMenuItem(title: L10n.keyboardRGB, action: nil, keyEquivalent: "")
        marqueeParent.submenu = marqueeMenu
        deskAndSoundMenu.addItem(marqueeParent)

        let deskAndSoundParent = NSMenuItem(title: L10n.deskAndSoundMenu, action: nil, keyEquivalent: "")
        deskAndSoundParent.submenu = deskAndSoundMenu

        // MARK: Shared Submenu — Christmas Mode (Flat 2 levels)
        let christmasMenu = NSMenu()
        christmasMenu.addItem(makeSectionHeader(L10n.christmasTriggerHeader))
        for mode in ChristmasMode.allCases {
            let item = NSMenuItem(
                title: L10n.christmasModeOption(mode),
                action: #selector(selectChristmasMode(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = mode.rawValue
            item.state = (settings.christmasMode == mode) ? .on : .off
            christmasMenu.addItem(item)
        }

        christmasMenu.addItem(.separator())
        christmasMenu.addItem(makeSectionHeader(L10n.christmasElementsHeader))

        let xmasSnowItem = NSMenuItem(
            title: L10n.christmasSnowToggle,
            action: #selector(toggleChristmasSnow),
            keyEquivalent: ""
        )
        xmasSnowItem.target = self
        xmasSnowItem.state = settings.christmasSnow ? .on : .off
        christmasMenu.addItem(xmasSnowItem)

        let xmasDecorItem = NSMenuItem(
            title: L10n.christmasDeskDecorToggle,
            action: #selector(toggleChristmasDeskDecor),
            keyEquivalent: ""
        )
        xmasDecorItem.target = self
        xmasDecorItem.state = settings.christmasDeskDecor ? .on : .off
        christmasMenu.addItem(xmasDecorItem)

        let xmasInteractionsItem = NSMenuItem(
            title: L10n.christmasInteractionsToggle,
            action: #selector(toggleChristmasInteractions),
            keyEquivalent: ""
        )
        xmasInteractionsItem.target = self
        xmasInteractionsItem.state = settings.christmasInteractions ? .on : .off
        christmasMenu.addItem(xmasInteractionsItem)

        christmasMenu.addItem(.separator())

        let randomOutfitItem = NSMenuItem(
            title: L10n.randomChristmasOutfit,
            action: #selector(applyRandomChristmasOutfitAction),
            keyEquivalent: ""
        )
        randomOutfitItem.target = self
        christmasMenu.addItem(randomOutfitItem)

        let giftItem = NSMenuItem(
            title: L10n.openChristmasBlindBox(
                unlocked: settings.unlockedGiftPrizes.count,
                total: ChristmasGiftPrize.allCases.count
            ),
            action: #selector(triggerChristmasGiftAction),
            keyEquivalent: ""
        )
        giftItem.target = self
        christmasMenu.addItem(giftItem)

        let christmasTitle = settings.effectiveChristmasActive
            ? L10n.christmasModeActiveMenu
            : L10n.christmasModeMenu
        let christmasParent = NSMenuItem(title: christmasTitle, action: nil, keyEquivalent: "")
        christmasParent.submenu = christmasMenu

        // MARK: Shared Submenu — Window (Flat 2 levels)
        let windowMenu = NSMenu()

        let winEditItem = NSMenuItem(
            title: L10n.resizeAndFlip,
            action: #selector(toggleEditMode),
            keyEquivalent: ""
        )
        winEditItem.target = self
        winEditItem.state = settings.isEditMode ? .on : .off
        windowMenu.addItem(winEditItem)

        let resetPosItem = NSMenuItem(
            title: L10n.resetPosition,
            action: #selector(resetPosition),
            keyEquivalent: ""
        )
        resetPosItem.target = self
        windowMenu.addItem(resetPosItem)

        windowMenu.addItem(.separator())

        let lockPosItem = NSMenuItem(
            title: L10n.lockPosition,
            action: #selector(toggleLockPosition),
            keyEquivalent: ""
        )
        lockPosItem.target = self
        lockPosItem.state = settings.lockPosition ? .on : .off
        lockPosItem.toolTip = L10n.lockPositionTooltip
        windowMenu.addItem(lockPosItem)

        let clickThroughItem = NSMenuItem(
            title: L10n.clickThrough,
            action: #selector(toggleClickThrough),
            keyEquivalent: ""
        )
        clickThroughItem.target = self
        clickThroughItem.state = settings.fullClickThrough ? .on : .off
        clickThroughItem.toolTip = L10n.clickThroughTooltip
        windowMenu.addItem(clickThroughItem)

        let autoHideFsItem = NSMenuItem(
            title: L10n.hideInFullscreen,
            action: #selector(toggleAutoHideFullscreen),
            keyEquivalent: ""
        )
        autoHideFsItem.target = self
        autoHideFsItem.state = settings.autoHideFullscreen ? .on : .off
        windowMenu.addItem(autoHideFsItem)

        windowMenu.addItem(.separator())
        windowMenu.addItem(makeSectionHeader(L10n.scale))
        let scaleOptions: [(String, Double)] = [
            ("75%", 0.75),
            ("100%", 1.00),
            ("125%", 1.25),
            ("150%", 1.50)
        ]
        for (label, value) in scaleOptions {
            let item = NSMenuItem(title: label, action: #selector(selectScale(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = NSNumber(value: value)
            item.state = (abs(Double(settings.scale) - value) < 0.02) ? .on : .off
            windowMenu.addItem(item)
        }

        windowMenu.addItem(.separator())
        windowMenu.addItem(makeSectionHeader(L10n.opacity))
        let opacityOptions: [(String, Double)] = [
            ("100%", 1.00),
            ("75%", 0.75),
            ("50%", 0.50)
        ]
        for (label, value) in opacityOptions {
            let item = NSMenuItem(title: label, action: #selector(selectWindowOpacity(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = NSNumber(value: value)
            item.state = (abs(settings.windowOpacity - value) < 0.02) ? .on : .off
            windowMenu.addItem(item)
        }

        let windowParent = NSMenuItem(title: L10n.window, action: nil, keyEquivalent: "")
        windowParent.submenu = windowMenu

        // MARK: Top-Level Assembly (Context Menu vs Status Bar Menu)
        if isContextMenu {
            if settings.duoMode {
                let topPlayItem = NSMenuItem(
                    title: L10n.playTogether,
                    action: #selector(triggerDuoInteractionNow),
                    keyEquivalent: ""
                )
                topPlayItem.target = self
                menu.addItem(topPlayItem)

                if let left = duoLeftBuddyParent { menu.addItem(left) }
                if let right = duoRightBuddyParent { menu.addItem(right) }
                if let duoSettings = duoSettingsParent { menu.addItem(duoSettings) }
            } else {
                if let companions = soloCompanionsParent { menu.addItem(companions) }
                if let wardrobe = soloWardrobeParent { menu.addItem(wardrobe) }
            }

            menu.addItem(christmasParent)
            menu.addItem(.separator())
            menu.addItem(deskAndSoundParent)
            menu.addItem(windowParent)

            let topEditItem = NSMenuItem(
                title: L10n.resizeAndFlip,
                action: #selector(toggleEditMode),
                keyEquivalent: ""
            )
            topEditItem.target = self
            topEditItem.state = settings.isEditMode ? .on : .off
            menu.addItem(topEditItem)

            menu.addItem(.separator())

            let hideItem = NSMenuItem(
                title: isPetVisible ? L10n.hideCompanion : L10n.showCompanion,
                action: #selector(toggleVisibility),
                keyEquivalent: HotkeyManager.shared.currentHotkey?.menuKeyEquivalent ?? ""
            )
            hideItem.target = self
            if let combo = HotkeyManager.shared.currentHotkey {
                hideItem.keyEquivalentModifierMask = combo.menuKeyEquivalentModifierMask
            }
            menu.addItem(hideItem)

            return menu
        }

        // Status Bar Menu layout
        if status.needsAttention {
            let attentionTitle = (status == .needsRestart)
                ? L10n.restartToRestoreInput
                : L10n.enableInputMonitoring
            let attentionItem = NSMenuItem(
                title: attentionTitle,
                action: #selector(openInputMonitoringSettings),
                keyEquivalent: ""
            )
            attentionItem.target = self
            menu.addItem(attentionItem)
            menu.addItem(.separator())
        }

        if !settings.duoMode {
            if let companions = soloCompanionsParent { menu.addItem(companions) }
            if let wardrobe = soloWardrobeParent { menu.addItem(wardrobe) }
        } else {
            if let duoSettings = duoSettingsParent { menu.addItem(duoSettings) }
            if let left = duoLeftBuddyParent { menu.addItem(left) }
            if let right = duoRightBuddyParent { menu.addItem(right) }
        }

        menu.addItem(deskAndSoundParent)
        menu.addItem(christmasParent)
        menu.addItem(windowParent)
        menu.addItem(.separator())

        let visItem = NSMenuItem(
            title: isPetVisible ? L10n.hideCompanion : L10n.showCompanion,
            action: #selector(toggleVisibility),
            keyEquivalent: HotkeyManager.shared.currentHotkey?.menuKeyEquivalent ?? ""
        )
        visItem.target = self
        if let combo = HotkeyManager.shared.currentHotkey {
            visItem.keyEquivalentModifierMask = combo.menuKeyEquivalentModifierMask
        }
        menu.addItem(visItem)

        // Settings submenu (Flat 2 levels)
        let settingsMenu = NSMenu()

        let autoStartItem = NSMenuItem(
            title: L10n.launchAtLogin,
            action: #selector(toggleAutoStart),
            keyEquivalent: ""
        )
        autoStartItem.target = self
        autoStartItem.state = isAutoStartEnabled() ? .on : .off
        settingsMenu.addItem(autoStartItem)

        let hotkeyLabel = HotkeyManager.shared.currentHotkey?.displayString ?? L10n.hotkeyNone
        let hotkeyItem = NSMenuItem(
            title: L10n.toggleVisibilityHotkeyMenuTitle(hotkeyLabel),
            action: #selector(openHotkeyRecorder),
            keyEquivalent: ""
        )
        hotkeyItem.target = self
        settingsMenu.addItem(hotkeyItem)

        let ecoItem = NSMenuItem(
            title: L10n.ecoMode,
            action: #selector(toggleEcoMode),
            keyEquivalent: ""
        )
        ecoItem.target = self
        ecoItem.state = !settings.highFrameRate ? .on : .off
        ecoItem.toolTip = L10n.ecoModeTooltip
        settingsMenu.addItem(ecoItem)

        if status.needsAttention {
            let resetTCCItem = NSMenuItem(
                title: L10n.resetPermissionCache,
                action: #selector(resetStaleTCCAndReauthorize),
                keyEquivalent: ""
            )
            resetTCCItem.target = self
            settingsMenu.addItem(resetTCCItem)
        }

        settingsMenu.addItem(.separator())

        let checkUpdatesItem = NSMenuItem(
            title: L10n.checkForUpdates,
            action: #selector(checkForUpdates),
            keyEquivalent: ""
        )
        checkUpdatesItem.target = self
        settingsMenu.addItem(checkUpdatesItem)

        let autoCheckUpdatesItem = NSMenuItem(
            title: L10n.autoCheckUpdates,
            action: #selector(toggleAutoCheckUpdates),
            keyEquivalent: ""
        )
        autoCheckUpdatesItem.target = self
        autoCheckUpdatesItem.state = settings.autoCheckUpdates ? .on : .off
        settingsMenu.addItem(autoCheckUpdatesItem)

        let autoRestartItem = NSMenuItem(
            title: L10n.autoRestartOnUpdate,
            action: #selector(toggleAutoRestartOnUpdate),
            keyEquivalent: ""
        )
        autoRestartItem.target = self
        autoRestartItem.state = settings.autoRestartOnUpdate ? .on : .off
        settingsMenu.addItem(autoRestartItem)

        settingsMenu.addItem(.separator())

        let quickGuideItem = NSMenuItem(
            title: L10n.quickGuideMenuItem,
            action: #selector(openWelcomeGuide),
            keyEquivalent: ""
        )
        quickGuideItem.target = self
        settingsMenu.addItem(quickGuideItem)

        let versionItem = NSMenuItem(
            title: L10n.version(currentAppVersion),
            action: nil,
            keyEquivalent: ""
        )
        versionItem.isEnabled = false
        settingsMenu.addItem(versionItem)

        let projectHomepageItem = NSMenuItem(
            title: L10n.menuProjectHomepage,
            action: #selector(openProjectHomepage(_:)),
            keyEquivalent: ""
        )
        projectHomepageItem.target = self
        settingsMenu.addItem(projectHomepageItem)

        let settingsParent = NSMenuItem(title: L10n.settings, action: nil, keyEquivalent: "")
        settingsParent.submenu = settingsMenu
        menu.addItem(settingsParent)

        // Top-level Language submenu with globe icon
        let langMenu = NSMenu()
        let systemDefaultItem = NSMenuItem(
            title: L10n.systemDefault,
            action: #selector(selectLanguage(_:)),
            keyEquivalent: ""
        )
        systemDefaultItem.target = self
        systemDefaultItem.representedObject = AppLanguage.auto.rawValue
        systemDefaultItem.state = (settings.language == AppLanguage.auto.rawValue) ? .on : .off
        langMenu.addItem(systemDefaultItem)
        langMenu.addItem(.separator())

        for lang in AppLanguage.concreteCases {
            let item = NSMenuItem(
                title: lang.nativeDisplayName,
                action: #selector(selectLanguage(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = lang.rawValue
            item.state = (settings.language == lang.rawValue) ? .on : .off
            langMenu.addItem(item)
        }
        let langItem = NSMenuItem(title: L10n.language, action: nil, keyEquivalent: "")
        if let globe = NSImage(systemSymbolName: "globe", accessibilityDescription: nil) {
            globe.isTemplate = true
            langItem.image = globe
        }
        langItem.submenu = langMenu
        menu.addItem(langItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: L10n.quitApp,
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        quitItem.target = self
        quitItem.keyEquivalentModifierMask = [.command]
        menu.addItem(quitItem)

        let restartAlternateItem = NSMenuItem(
            title: L10n.restartApp,
            action: #selector(relaunchApp),
            keyEquivalent: "q"
        )
        restartAlternateItem.target = self
        restartAlternateItem.keyEquivalentModifierMask = [.command, .option]
        restartAlternateItem.isAlternate = true
        menu.addItem(restartAlternateItem)

        return menu
    }

    // MARK: - Actions

    @objc private func openInputMonitoringSettings() {
        if InputEngine.shared.status == .needsRestart {
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.messageText = L10n.restartAlertTitle
            alert.informativeText = L10n.restartAlertBody(path: Bundle.main.bundlePath)
            alert.addButton(withTitle: L10n.restartApp)
            alert.addButton(withTitle: L10n.openSettings)
            alert.addButton(withTitle: L10n.cancel)
            let response = alert.runModal()
            if response == .alertFirstButtonReturn {
                relaunchApp()
                return
            }
            if response != .alertSecondButtonReturn { return }
        }
        showPermissionSettingsWithDragGuide()
    }

    private func showPermissionSettingsWithDragGuide() {
        guard InputEngine.shared.status.needsAttention else { return }
        InputEngine.shared.isPermissionGuideVisible = true
        InputEngine.shared.requestPermissionsAndOpenSettings()

        let guide: PermissionGuideWindow
        if let existing = permissionGuideWindow {
            guide = existing
        } else {
            let created = PermissionGuideWindow()
            created.onResetStaleCache = { [weak self] in
                self?.performTCCResetAndRelaunch()
            }
            created.onRelaunchApp = { [weak self] in
                self?.relaunchApp()
            }
            permissionGuideWindow = created
            guide = created
        }
        guide.presentNearSystemSettings()
    }

    @objc private func resetStaleTCCAndReauthorize() {
        performTCCResetAndRelaunch()
    }

    private func performTCCResetAndRelaunch() {
        _ = InputEngine.shared.resetStaleTCCPermission()
        UserDefaults.standard.set(true, forKey: "kkPaw.AutoPromptListenEventOnce")
        UserDefaults.standard.synchronize()
        let bundleURL = Bundle.main.bundleURL
        let config = NSWorkspace.OpenConfiguration()
        config.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: bundleURL, configuration: config) { _, _ in
            DispatchQueue.main.async {
                NSApp.terminate(nil)
            }
        }
    }

    @objc private func openHotkeyRecorder() {
        let panel: HotkeyRecorderPanel
        if let existing = hotkeyRecorderPanel {
            panel = existing
        } else {
            let created = HotkeyRecorderPanel()
            hotkeyRecorderPanel = created
            panel = created
        }
        panel.present()
    }

    @objc private func toggleVisibility() {
        isPetVisible.toggle()
        if isPetVisible {
            if CatSettings.shared.autoHideFullscreen {
                refreshFullscreenAutoHide(now: CACurrentMediaTime(), wakeOnUnhide: false)
            } else if hiddenByFullscreen {
                hiddenByFullscreen = false
            }
            overlayWindow.applyEffectiveOpacity(hiddenByFullscreen: hiddenByFullscreen)
            lastFrameTime = CACurrentMediaTime()
            overlayWindow.catView.needsDisplay = true
            overlayWindow.orderFrontRegardless()
            overlayWindow.catView.updateHoverAndClickThrough()
            wakeRenderLoopIfNeeded(forceActive: true)
        } else {
            CatSettings.shared.isEditMode = false
            KeySoundEngine.shared.resetAllKeys()
            KeySoundEngine.shared.stopAll()
            overlayWindow.applyEffectiveOpacity(hiddenByFullscreen: hiddenByFullscreen)
            applyCadence(.paused)
            overlayWindow.orderOut(nil)
        }
    }

    @objc private func toggleLockPosition() {
        CatSettings.shared.lockPosition.toggle()
        overlayWindow.catView.updateHoverAndClickThrough()
    }

    @objc private func toggleClickThrough() {
        CatSettings.shared.fullClickThrough.toggle()
        overlayWindow.catView.updateHoverAndClickThrough()
    }

    @objc private func toggleEcoMode() {
        CatSettings.shared.highFrameRate.toggle()
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func checkForUpdates() {
        UpdateManager.shared.checkForUpdates(manual: true)
    }

    @objc private func toggleAutoCheckUpdates() {
        CatSettings.shared.autoCheckUpdates.toggle()
        if CatSettings.shared.autoCheckUpdates {
            UpdateManager.shared.scheduleAutomaticCheckIfNeeded()
        }
    }

    @objc private func toggleAutoRestartOnUpdate() {
        CatSettings.shared.autoRestartOnUpdate.toggle()
    }

    @objc func openProjectHomepage(_ sender: Any?) {
        if let url = URL(string: "https://github.com/intelKANG/kkPaw") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - Launch at Login (macOS LaunchAgent)

    private var launchAgentsDirectoryURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents", isDirectory: true)
    }

    private var launchAgentURL: URL {
        launchAgentsDirectoryURL.appendingPathComponent("com.kang.kkpaw.plist")
    }

    private var legacyLaunchAgentURLs: [URL] {
        [
            launchAgentsDirectoryURL.appendingPathComponent("com.kang.kkcat.plist"),
            launchAgentsDirectoryURL.appendingPathComponent("com.chanke.kurocat.plist")
        ]
    }

    private func isAutoStartEnabled() -> Bool {
        let fm = FileManager.default
        if fm.fileExists(atPath: launchAgentURL.path) { return true }
        return legacyLaunchAgentURLs.contains { fm.fileExists(atPath: $0.path) }
    }

    @discardableResult
    private func setAutoStartEnabled(_ enable: Bool) -> Bool {
        let fm = FileManager.default
        let url = launchAgentURL
        for legacyURL in legacyLaunchAgentURLs where fm.fileExists(atPath: legacyURL.path) {
            try? fm.removeItem(at: legacyURL)
        }
        if enable {
            do {
                try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                let appPath = Bundle.main.bundlePath
                let plist: [String: Any] = [
                    "Label": "com.kang.kkpaw",
                    "ProgramArguments": ["/usr/bin/open", "-a", appPath],
                    "RunAtLoad": true,
                    "KeepAlive": false
                ]
                let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
                try data.write(to: url, options: .atomic)
                return true
            } catch {
                return false
            }
        } else {
            do {
                if fm.fileExists(atPath: url.path) {
                    try fm.removeItem(at: url)
                }
                return true
            } catch {
                return false
            }
        }
    }

    @objc private func toggleAutoStart() {
        _ = setAutoStartEnabled(!isAutoStartEnabled())
    }

    @objc private func toggleKeyBadges() {
        CatSettings.shared.showKeyBadges.toggle()
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func toggleKeyLegends() {
        CatSettings.shared.showKeyLegends.toggle()
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func toggleMusicHeadphones() {
        CatSettings.shared.musicHeadphones.toggle()
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func disableKeyboardMarquee() {
        CatSettings.shared.keyboardMarquee = false
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectKeyboardMarqueeMode(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let mode = KeyboardMarqueeMode(rawValue: raw) else { return }
        CatSettings.shared.keyboardMarquee = true
        CatSettings.shared.marqueeMode = mode
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func toggleAutoHideFullscreen() {
        CatSettings.shared.autoHideFullscreen.toggle()
        refreshFullscreenAutoHide(now: CACurrentMediaTime(), wakeOnUnhide: false)
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    private static func isOtherAppFullscreen(on targetScreen: NSScreen?) -> Bool {
        guard let screen = targetScreen ?? NSScreen.main else {
            return false
        }
        guard let front = NSWorkspace.shared.frontmostApplication,
              front.processIdentifier != ProcessInfo.processInfo.processIdentifier,
              front.bundleIdentifier != "com.apple.finder" else {
            return false
        }
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return false
        }

        let screenBounds: CGRect
        if let screenNum = (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value {
            screenBounds = CGDisplayBounds(CGDirectDisplayID(screenNum))
        } else {
            let primaryHeight = NSScreen.screens.first?.frame.height ?? screen.frame.height
            screenBounds = CGRect(
                x: screen.frame.origin.x,
                y: primaryHeight - screen.frame.maxY,
                width: screen.frame.width,
                height: screen.frame.height
            )
        }

        let maxFullscreenLayer = Int(CGWindowLevelForKey(.statusWindow))
        let pid = front.processIdentifier
        for w in list {
            guard let ownerPID = w[kCGWindowOwnerPID as String] as? pid_t, ownerPID == pid,
                  let layer = w[kCGWindowLayer as String] as? Int,
                  layer >= 0 && layer < maxFullscreenLayer,
                  (w[kCGWindowAlpha as String] as? Double ?? 1.0) > 0.01,
                  let boundsDict = w[kCGWindowBounds as String] as? [String: Any],
                  let rect = CGRect(dictionaryRepresentation: boundsDict as CFDictionary) else { continue }
            let intersection = rect.intersection(screenBounds)
            if !intersection.isNull,
               intersection.width >= screenBounds.width - 2,
               intersection.height >= screenBounds.height - 2 {
                return true
            }
        }
        return false
    }

    @objc private func toggleEditMode() {
        if !isPetVisible {
            isPetVisible = true
            CatSettings.shared.isEditMode = true
            overlayWindow.applyEffectiveOpacity(hiddenByFullscreen: hiddenByFullscreen)
            overlayWindow.orderFrontRegardless()
        } else {
            CatSettings.shared.isEditMode.toggle()
        }
        overlayWindow.catView.needsDisplay = true
        overlayWindow.catView.updateHoverAndClickThrough()
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectLanguage(_ sender: NSMenuItem) {
        guard let code = sender.representedObject as? String else { return }
        CatSettings.shared.language = code
        permissionGuideWindow?.refreshCopy()
        hotkeyRecorderPanel?.refreshCopy()
        WelcomeGuideWindowController.shared.refreshLanguage()
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func openWelcomeGuide() {
        presentWelcomeGuide()
    }

    private func presentWelcomeGuide() {
        var lastDuoMode = CatSettings.shared.duoMode
        let avoidRect: NSRect? = (permissionGuideWindow?.isVisible == true) ? permissionGuideWindow?.frame : nil
        WelcomeGuideWindowController.shared.show(settings: CatSettings.shared, avoidingFrame: avoidRect) { [weak self] in
            guard let self else { return }
            let nowDuoMode = CatSettings.shared.duoMode
            let enteredDuo = (!lastDuoMode && nowDuoMode)
            lastDuoMode = nowDuoMode
            self.overlayWindow.syncCanvasSizeForDuoMode()
            self.syncAssignedWardrobeToPhysics()
            self.overlayWindow.catView.invalidateCachedLayerPoses()
            self.overlayWindow.catView.needsDisplay = true
            self.statusItem?.menu?.update()
            self.wakeRenderLoopIfNeeded(forceActive: true)
            if enteredDuo {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
                    guard let self, CatSettings.shared.duoMode else { return }
                    self.overlayWindow.catView.duoEngine.triggerRandomInteraction()
                    self.overlayWindow.catView.needsDisplay = true
                    self.wakeRenderLoopIfNeeded(forceActive: true)
                }
            }
        }
    }

    @objc private func selectScale(_ sender: NSMenuItem) {
        guard let num = sender.representedObject as? NSNumber else { return }
        if !isPetVisible {
            isPetVisible = true
            overlayWindow.applyEffectiveOpacity(hiddenByFullscreen: hiddenByFullscreen)
            overlayWindow.orderFrontRegardless()
        }
        overlayWindow.applyScale(CGFloat(num.doubleValue))
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectWindowOpacity(_ sender: NSMenuItem) {
        guard let num = sender.representedObject as? NSNumber else { return }
        CatSettings.shared.windowOpacity = num.doubleValue
        overlayWindow.applyEffectiveOpacity(hiddenByFullscreen: hiddenByFullscreen)
    }

    @objc private func toggleDuoMode() {
        CatSettings.shared.duoMode.toggle()
        overlayWindow.syncCanvasSizeForDuoMode()
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
        if CatSettings.shared.duoMode {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                guard let self, CatSettings.shared.duoMode else { return }
                self.overlayWindow.catView.duoEngine.triggerRandomInteraction()
                self.overlayWindow.catView.needsDisplay = true
                self.wakeRenderLoopIfNeeded(forceActive: true)
            }
        }
    }

    @objc private func swapDuoSides() {
        swapDuoCompanions()
    }

    private func swapDuoCompanions() {
        let settings = CatSettings.shared
        let oldLeftHat = settings.hat
        let oldRightHat = settings.partnerHat
        let oldLeftAccessory = settings.accessory
        let oldRightAccessory = settings.partnerAccessory
        settings.swapDuoBuddies()
        settings.hat = oldRightHat
        settings.partnerHat = oldLeftHat
        settings.accessory = oldRightAccessory
        settings.partnerAccessory = oldLeftAccessory
        overlayWindow.catView.duoEngine.leftPhysics.assignedHat = settings.hat
        overlayWindow.catView.duoEngine.rightPhysics.assignedHat = settings.partnerHat
        overlayWindow.catView.duoEngine.leftPhysics.assignedAccessory = settings.accessory
        overlayWindow.catView.duoEngine.rightPhysics.assignedAccessory = settings.partnerAccessory
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectHat(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let hat = CatHat(rawValue: raw) else { return }
        CatSettings.shared.hat = hat
        overlayWindow.catView.duoEngine.leftPhysics.assignedHat = hat
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectPartnerHat(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let hat = CatHat(rawValue: raw) else { return }
        CatSettings.shared.partnerHat = hat
        overlayWindow.catView.duoEngine.rightPhysics.assignedHat = hat
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectAccessory(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let accessory = CatAccessory(rawValue: raw) else { return }
        CatSettings.shared.accessory = accessory
        overlayWindow.catView.duoEngine.leftPhysics.assignedAccessory = accessory
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectPartnerAccessory(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let accessory = CatAccessory(rawValue: raw) else { return }
        CatSettings.shared.partnerAccessory = accessory
        overlayWindow.catView.duoEngine.rightPhysics.assignedAccessory = accessory
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func clearPrimaryAccessories() {
        CatSettings.shared.hat = .none
        CatSettings.shared.accessory = .none
        overlayWindow.catView.duoEngine.leftPhysics.assignedHat = .none
        overlayWindow.catView.duoEngine.leftPhysics.assignedAccessory = .none
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func clearPartnerAccessories() {
        CatSettings.shared.partnerHat = .none
        CatSettings.shared.partnerAccessory = .none
        overlayWindow.catView.duoEngine.rightPhysics.assignedHat = .none
        overlayWindow.catView.duoEngine.rightPhysics.assignedAccessory = .none
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectDuoSpacing(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let spacing = DuoSpacing(rawValue: raw) else { return }
        CatSettings.shared.duoSpacing = spacing
        overlayWindow.syncCanvasSizeForDuoMode()
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectDuoFrequency(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let freq = DuoActivityFrequency(rawValue: raw) else { return }
        CatSettings.shared.duoFrequency = freq
    }

    @objc private func triggerDuoInteractionNow() {
        guard CatSettings.shared.duoMode else { return }
        overlayWindow.catView.duoEngine.triggerRandomInteraction()
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectCoatTheme(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let coat = CatCoatTheme(rawValue: raw) else { return }
        CatSettings.shared.coatTheme = coat
        CatSettings.shared.eyeTheme = coat.defaultEyeTheme
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectPartnerCoatTheme(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let coat = CatCoatTheme(rawValue: raw) else { return }
        CatSettings.shared.partnerCoatTheme = coat
        CatSettings.shared.partnerEyeTheme = coat.defaultEyeTheme
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectKeyboardTheme(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let theme = KeyboardTheme(rawValue: raw) else { return }
        CatSettings.shared.keyboardTheme = theme
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectPointerPadMode(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let mode = PointerPadMode(rawValue: raw) else { return }
        CatSettings.shared.pointerPadMode = mode
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectKeySoundProfile(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let profile = KeySoundProfile(rawValue: raw) else { return }
        CatSettings.shared.keySoundProfile = profile
        if profile == .off {
            KeySoundEngine.shared.resetAllKeys()
            syncPurrAudio()
        } else {
            KeySoundEngine.shared.playKeyDown(.f, profile: profile)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.055) {
                KeySoundEngine.shared.playKeyUp(.f, profile: profile)
            }
        }
    }

    @objc private func togglePurrSound() {
        CatSettings.shared.purrSoundEnabled.toggle()
        syncPurrAudio()
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectChristmasMode(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let mode = ChristmasMode(rawValue: raw) else { return }
        CatSettings.shared.christmasMode = mode
        refreshChristmasSeasonIfNeeded(forceIconRefresh: true)
        if CatSettings.shared.effectiveChristmasActive {
            wakeRenderLoopIfNeeded(forceActive: true)
        }
    }

    @objc private func toggleChristmasSnow() {
        CatSettings.shared.christmasSnow.toggle()
        overlayWindow.catView.invalidateCachedLayerPoses()
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func toggleChristmasDeskDecor() {
        CatSettings.shared.christmasDeskDecor.toggle()
        overlayWindow.catView.invalidateCachedLayerPoses()
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func toggleChristmasInteractions() {
        CatSettings.shared.christmasInteractions.toggle()
        overlayWindow.catView.invalidateCachedLayerPoses()
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func applyRandomChristmasOutfitAction() {
        let settings = CatSettings.shared
        if !settings.effectiveChristmasActive {
            settings.christmasMode = .on
            refreshChristmasSeasonIfNeeded(forceIconRefresh: true)
        }
        if !isPetVisible {
            isPetVisible = true
            overlayWindow.applyEffectiveOpacity(hiddenByFullscreen: hiddenByFullscreen)
            overlayWindow.orderFrontRegardless()
        }
        settings.applyRandomChristmasOutfit()
        syncAssignedWardrobeToPhysics()
        KeySoundEngine.shared.playHolidayChime(.bellTap)
        overlayWindow.catView.invalidateCachedLayerPoses()
        overlayWindow.catView.needsDisplay = true
        statusItem?.menu?.update()
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func triggerChristmasGiftAction() {
        let settings = CatSettings.shared
        if !settings.effectiveChristmasActive {
            settings.christmasMode = .on
            refreshChristmasSeasonIfNeeded(forceIconRefresh: true)
        }
        if !isPetVisible {
            isPetVisible = true
            overlayWindow.applyEffectiveOpacity(hiddenByFullscreen: hiddenByFullscreen)
            overlayWindow.orderFrontRegardless()
        }
        overlayWindow.spawnInteractiveChristmasGift()
        statusItem?.menu?.update()
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectEyeTheme(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let theme = EyeColorTheme(rawValue: raw) else { return }
        CatSettings.shared.eyeTheme = theme
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectPartnerEyeTheme(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let theme = EyeColorTheme(rawValue: raw) else { return }
        CatSettings.shared.partnerEyeTheme = theme
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func resetPosition() {
        if !isPetVisible {
            isPetVisible = true
            overlayWindow.orderFrontRegardless()
        }
        overlayWindow.resetPosition()
        if CatSettings.shared.autoHideFullscreen {
            refreshFullscreenAutoHide(now: CACurrentMediaTime(), wakeOnUnhide: false)
        } else if hiddenByFullscreen {
            hiddenByFullscreen = false
        }
        overlayWindow.applyEffectiveOpacity(hiddenByFullscreen: hiddenByFullscreen)
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func relaunchApp() {
        let bundleURL = Bundle.main.bundleURL
        let config = NSWorkspace.OpenConfiguration()
        config.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: bundleURL, configuration: config) { _, _ in
            DispatchQueue.main.async {
                NSApp.terminate(nil)
            }
        }
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    // MARK: - Crisp Vector Menu Bar Cat Silhouette Icon

    private func makeMenuBarCatIcon() -> NSImage {
        let isChristmas = CatSettings.shared.effectiveChristmasActive
        let size = NSSize(width: 18, height: 18)
        let img = NSImage(size: size, flipped: true) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.setFillColor(NSColor.black.cgColor)

            if isChristmas {
                // Cat silhouette shifted slightly down so a jaunty template Santa hat perches on the crown/left ear
                let headPath = CGMutablePath()
                headPath.move(to: CGPoint(x: 3.0, y: 10.0))
                headPath.addLine(to: CGPoint(x: 3.4, y: 7.8))
                headPath.addQuadCurve(to: CGPoint(x: 10.6, y: 6.8), control: CGPoint(x: 7.0, y: 7.1))
                headPath.addLine(to: CGPoint(x: 14.5, y: 3.8))
                headPath.addLine(to: CGPoint(x: 15.0, y: 10.0))
                headPath.addCurve(to: CGPoint(x: 9.0, y: 17.0), control1: CGPoint(x: 16.0, y: 14.3), control2: CGPoint(x: 13.0, y: 17.0))
                headPath.addCurve(to: CGPoint(x: 3.0, y: 10.0), control1: CGPoint(x: 5.0, y: 17.0), control2: CGPoint(x: 2.0, y: 14.3))
                headPath.closeSubpath()

                // Punch out cute cat eyes
                headPath.addEllipse(in: CGRect(x: 5.4, y: 10.3, width: 2.4, height: 2.2))
                headPath.addEllipse(in: CGRect(x: 10.2, y: 10.3, width: 2.4, height: 2.2))

                ctx.addPath(headPath)
                ctx.fillPath(using: .evenOdd)

                // Tilted Santa cap perched above the negative-space cutout brim
                let capPath = CGMutablePath()
                capPath.move(to: CGPoint(x: 2.8, y: 5.9))
                capPath.addQuadCurve(to: CGPoint(x: 10.8, y: 5.0), control: CGPoint(x: 6.7, y: 4.8))
                capPath.addCurve(to: CGPoint(x: 2.8, y: 2.8), control1: CGPoint(x: 9.4, y: 1.4), control2: CGPoint(x: 5.6, y: 0.7))
                capPath.addQuadCurve(to: CGPoint(x: 2.8, y: 5.9), control: CGPoint(x: 4.0, y: 4.2))
                capPath.closeSubpath()
                ctx.addPath(capPath)
                ctx.fillPath()

                // Crisp pom-pom dot at the drooping tip
                ctx.fillEllipse(in: CGRect(x: 0.5, y: 2.4, width: 2.6, height: 2.6))
                return true
            }

            // Cute cat head silhouette with ears
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 3.0, y: 8.5))
            path.addLine(to: CGPoint(x: 3.5, y: 2.5))
            path.addLine(to: CGPoint(x: 7.2, y: 6.0))
            path.addQuadCurve(to: CGPoint(x: 10.8, y: 6.0), control: CGPoint(x: 9.0, y: 5.5))
            path.addLine(to: CGPoint(x: 14.5, y: 2.5))
            path.addLine(to: CGPoint(x: 15.0, y: 8.5))
            path.addCurve(to: CGPoint(x: 9.0, y: 15.5), control1: CGPoint(x: 16.0, y: 12.8), control2: CGPoint(x: 13.0, y: 15.5))
            path.addCurve(to: CGPoint(x: 3.0, y: 8.5), control1: CGPoint(x: 5.0, y: 15.5), control2: CGPoint(x: 2.0, y: 12.8))
            path.closeSubpath()

            // Punch out cute cat eyes
            path.addEllipse(in: CGRect(x: 5.4, y: 8.8, width: 2.4, height: 2.2))
            path.addEllipse(in: CGRect(x: 10.2, y: 8.8, width: 2.4, height: 2.2))

            ctx.addPath(path)
            ctx.fillPath(using: .evenOdd)
            return true
        }
        img.isTemplate = true
        return img
    }
}
