import Foundation
import AppKit
import QuartzCore

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private enum RenderCadence: Equatable {
        case paused
        case idleSlow
        case active30
        case active60

        var interval: TimeInterval? {
            switch self {
            case .paused:   return nil
            case .idleSlow: return 1.0 / 30.0 // 30 FPS silky-smooth breathing/tail sway when awake & idle
            case .active30: return 1.0 / 30.0 // 30 FPS eco active
            case .active60: return 1.0 / 60.0 // 60 FPS silky-smooth active
            }
        }

        var tolerance: TimeInterval {
            switch self {
            case .paused:   return 0
            case .idleSlow: return 0.004      // Low-jitter timer coalescing for smooth 30 FPS idle sway
            case .active30: return 0.003
            case .active60: return 0.0015
            }
        }
    }

    private var statusItem: NSStatusItem!
    private var overlayWindow: OverlayWindow!
    private var permissionGuideWindow: PermissionGuideWindow?
    private var renderTimer: Timer?
    private var currentCadence: RenderCadence = .paused
    private var lastFrameTime: CFTimeInterval = CACurrentMediaTime()
    private var lastRenderStepTime: CFTimeInterval = 0
    private var activeHoldUntil: CFTimeInterval = 0
    private var lastFullscreenCheckTime: CFTimeInterval = 0
    private var fullscreenTransitionWorkItem: DispatchWorkItem?
    private var workspaceObservers: [NSObjectProtocol] = []
    private var appObservers: [NSObjectProtocol] = []

    private var hiddenByFullscreen = false
    private var isSystemAsleep = false
    private var isScreenAsleep = false
    private var isSessionActive = true
    private var isPetVisible = true
    private var isHandingOverToNewerCopy = false

    private var currentAppVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.4.0"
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

        overlayWindow = OverlayWindow()
        overlayWindow.applyEffectiveOpacity(hiddenByFullscreen: hiddenByFullscreen)
        overlayWindow.orderFrontRegardless()

        let catView = overlayWindow.catView
        catView.onRequestPermission = { [weak self] in
            self?.openInputMonitoringSettings()
        }
        catView.onRightClickMenu = { [weak self] event in
            guard let self else { return }
            let menu = self.buildMenu(isContextMenu: true)
            NSMenu.popUpContextMenu(menu, with: event, for: self.overlayWindow.catView)
        }
        catView.onWakeActive = { [weak self] in
            self?.wakeRenderLoopIfNeeded(forceActive: true)
        }

        setupWorkspaceObservers()

        // Wire dual-layer InputEngine -> DuoEngine & event-driven scheduler wakeup
        let engine = InputEngine.shared
        engine.onKeyDown = { [weak self] key in
            let work = { [weak self] in
                guard let self else { return }
                self.overlayWindow.catView.duoEngine.routeKeyDown(key)
                self.wakeRenderLoopIfNeeded(forceActive: true)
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
        if UserDefaults.standard.bool(forKey: autoPromptKey) || UserDefaults.standard.bool(forKey: legacyAutoPromptKey) {
            UserDefaults.standard.removeObject(forKey: autoPromptKey)
            UserDefaults.standard.removeObject(forKey: legacyAutoPromptKey)
            if InputEngine.shared.status == .needsPermission {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
                    self?.showPermissionSettingsWithDragGuide()
                }
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        if isHandingOverToNewerCopy { return }
        fullscreenTransitionWorkItem?.cancel()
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
                self.applyCadence(.paused)
            }
        )
        workspaceObservers.append(
            wsCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
                guard let self else { return }
                self.isSystemAsleep = false
                self.lastFrameTime = CACurrentMediaTime()
                self.wakeRenderLoopIfNeeded(forceActive: true)
            }
        )
        workspaceObservers.append(
            wsCenter.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
                guard let self else { return }
                self.isScreenAsleep = true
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
        let hasDirectInput = (now - lastDirectInput) < 1.0
            || !input.activeKeys.isEmpty
            || input.leftMouseDown || input.rightMouseDown || input.otherMouseDown
        let mouseNearPet = overlayWindow.frame.insetBy(dx: -40, dy: -40).contains(NSEvent.mouseLocation)
        let mouseFast = hypot(input.mouseVelocity.dx, input.mouseVelocity.dy) > 1200

        let wasPaused = (currentCadence == .paused)
        let wasIdleSlow = (currentCadence == .idleSlow)
        let mouseRecentlyMoved = (now - input.lastMouseMoveTime) < 0.45
        let shouldPromoteActive = forceActive || wasPaused || wasIdleSlow || hasDirectInput || mouseRecentlyMoved || mouseNearPet || mouseFast

        guard shouldPromoteActive else {
            return
        }

        activeHoldUntil = max(activeHoldUntil, now + 0.55)
        let target = preferredActiveCadence
        let prevFrameTime = lastFrameTime

        if currentCadence != target {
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

        // Sub-step in <= 40ms increments so .idleSlow (125ms) advances real-time sleep/breathing accurately
        let maxStep: CGFloat = 1.0 / 25.0
        if totalDt <= maxStep {
            duo.step(dt: max(totalDt, 1.0 / 240.0), windowFrameInScreen: windowFrame)
        } else {
            var remaining = totalDt
            while remaining > 0.0001 {
                let chunk = min(remaining, maxStep)
                duo.step(dt: chunk, windowFrameInScreen: windowFrame)
                remaining -= chunk
            }
        }

        view.updateHoverAndClickThrough()

        if view.poseNeedsDisplay() {
            view.needsDisplay = true
        }

        let nextCadence = computeDesiredCadence(now: now, wasBlinking: wasBlinking, wasYawning: wasYawning)
        applyCadence(nextCadence)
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

        if duo.isDeeplySettled && !duo.isMusicVibing && !settings.isEditMode && !view.isDraggingOrResizing && now >= activeHoldUntil {
            return .paused
        }

        let lastDirectInput = max(input.lastKeyActivityTime, input.lastMouseClickTime)
        // Promote to full 60 FPS whenever the cursor moves ANYWHERE on screen so 2.5D head/eye tracking is buttery smooth!
        let mouseMoving = (now - input.lastMouseMoveTime) < 0.55

        let partnerActive = settings.duoMode && (
            !partner.sparkles.isEmpty
            || partner.petHeadIntensity > 0.02 || partner.petBodyIntensity > 0.02
            || partner.huntIntensity.value > 0.02 || partner.scruffDrag.value > 0.02
            || partner.angerIntensity.value > 0.02 || partner.dizzyIntensity.value > 0.02
            || partner.scruffDizzyIntensity.value > 0.02
            || abs(partner.lieIntensity.value - partner.lieIntensity.target) > 0.04
            || partner.isYawning
            || (partner.sleepiness < 0.95 && partner.isBlinking)
        )

        let isActive = now < activeHoldUntil
            || (now - lastDirectInput) < 1.15
            || mouseMoving
            || !input.activeKeys.isEmpty
            || input.leftMouseDown || input.rightMouseDown || input.middleMouseDown || input.otherMouseDown
            || view.isDraggingOrResizing
            || duo.isInteractionActive
            || duo.isMusicVibing
            || duo.isAnySoloPlaying
            || partnerActive
            || physics.isMarqueeAnimating
            || !physics.keyGlow.isEmpty || !physics.floatingKeycaps.isEmpty || !physics.sparkles.isEmpty
            || physics.petHeadIntensity > 0.02 || physics.petBodyIntensity > 0.02
            || physics.huntIntensity.value > 0.02 || physics.scruffDrag.value > 0.02
            || physics.angerIntensity.value > 0.02 || physics.dizzyIntensity.value > 0.02
            || physics.scruffDizzyIntensity.value > 0.02
            || abs(physics.lieIntensity.value - physics.lieIntensity.target) > 0.04
            || wasYawning || physics.isYawning
            || (physics.sleepiness < 0.95 && (wasBlinking || physics.isBlinking))

        // Active interactions, typing, cursor tracking, and music-vibing run at preferredActiveCadence (60 FPS, or 30 FPS in Eco Mode);
        // quiet awake idle runs at .idleSlow (30 FPS) for silky-smooth breathing & tail sway; deep sleep drops to .paused (0 Hz).
        return isActive ? preferredActiveCadence : .idleSlow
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
        menu.removeAllItems()
        for item in buildMenu(isContextMenu: false).items {
            item.menu?.removeItem(item)
            menu.addItem(item)
        }
    }

    private func shortBuddyName(_ coat: CatCoatTheme, en: Bool) -> String {
        switch coat {
        case .silverWuhua:  return en ? "Wuhua · Silver Shaded" : "五花 · 银渐层"
        case .silverShaded: return en ? "Milkee · Silver Shaded" : "Milkee · 银渐层"
        case .tabbyMittens: return en ? "Matcha · Tabby" : "抹茶 · 狸花"
        case .classicBlack: return en ? "Black Cat" : "小黑猫"
        case .siamese:      return en ? "Siamese" : "暹罗猫"
        case .shorthair:    return en ? "Silver Tabby" : "美短银虎斑"
        case .orangeWhite:  return en ? "Orange & White" : "橘白猫"
        }
    }

    private func compactBuddyLabel(_ coat: CatCoatTheme, en: Bool) -> String {
        let full = shortBuddyName(coat, en: en)
        if let range = full.range(of: " · ") {
            return String(full[..<range.lowerBound])
        }
        return full
    }

    private func buildMenu(isContextMenu: Bool) -> NSMenu {
        let menu = NSMenu()
        let engine = InputEngine.shared
        engine.rolloverDayIfNeeded()
        let status = engine.status
        let settings = CatSettings.shared
        let en = settings.isEnglish

        func tr(_ zh: String, _ eng: String) -> String { en ? eng : zh }

        // MARK: Shared Submenu 1 — 伙伴 / Companions
        let companionsMenu = NSMenu()
        let featuredCoats: [CatCoatTheme] = [.silverWuhua, .silverShaded, .tabbyMittens]
        let classicCoats: [CatCoatTheme] = [.classicBlack, .siamese, .shorthair, .orangeWhite]

        func populateCoatItems(into targetMenu: NSMenu, selected: CatCoatTheme, action: Selector) {
            for coat in featuredCoats {
                let item = NSMenuItem(title: shortBuddyName(coat, en: en), action: action, keyEquivalent: "")
                item.target = self
                item.representedObject = coat.rawValue
                item.state = (selected == coat) ? .on : .off
                targetMenu.addItem(item)
            }
            targetMenu.addItem(.separator())
            for coat in classicCoats {
                let item = NSMenuItem(title: shortBuddyName(coat, en: en), action: action, keyEquivalent: "")
                item.target = self
                item.representedObject = coat.rawValue
                item.state = (selected == coat) ? .on : .off
                targetMenu.addItem(item)
            }
        }

        let duoToggleItem = NSMenuItem(
            title: tr("搭档模式", "Duo Mode"),
            action: #selector(toggleDuoMode),
            keyEquivalent: ""
        )
        duoToggleItem.target = self
        duoToggleItem.state = settings.duoMode ? .on : .off
        companionsMenu.addItem(duoToggleItem)
        companionsMenu.addItem(.separator())

        if !settings.duoMode {
            populateCoatItems(into: companionsMenu, selected: settings.coatTheme, action: #selector(selectCoatTheme(_:)))
        } else {
            let leftMenu = NSMenu()
            populateCoatItems(into: leftMenu, selected: settings.coatTheme, action: #selector(selectCoatTheme(_:)))
            let leftLabel = compactBuddyLabel(settings.coatTheme, en: en)
            let leftParent = NSMenuItem(
                title: tr("左 · \(leftLabel)", "Left · \(leftLabel)"),
                action: nil,
                keyEquivalent: ""
            )
            leftParent.submenu = leftMenu
            companionsMenu.addItem(leftParent)

            let rightMenu = NSMenu()
            populateCoatItems(into: rightMenu, selected: settings.partnerCoatTheme, action: #selector(selectPartnerCoatTheme(_:)))
            let rightLabel = compactBuddyLabel(settings.partnerCoatTheme, en: en)
            let rightParent = NSMenuItem(
                title: tr("右 · \(rightLabel)", "Right · \(rightLabel)"),
                action: nil,
                keyEquivalent: ""
            )
            rightParent.submenu = rightMenu
            companionsMenu.addItem(rightParent)

            let swapItem = NSMenuItem(
                title: tr("左右互换", "Swap Sides"),
                action: #selector(swapDuoSides),
                keyEquivalent: ""
            )
            swapItem.target = self
            companionsMenu.addItem(swapItem)

            let freqMenu = NSMenu()
            let freqOptions: [(DuoActivityFrequency, String, String)] = [
                (.quiet, "安静", "Quiet"),
                (.normal, "正常", "Normal"),
                (.lively, "活泼", "Lively")
            ]
            for (freq, zhTitle, enTitle) in freqOptions {
                let item = NSMenuItem(title: tr(zhTitle, enTitle), action: #selector(selectDuoFrequency(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = freq.rawValue
                item.state = (settings.duoFrequency == freq) ? .on : .off
                freqMenu.addItem(item)
            }
            let freqParent = NSMenuItem(title: tr("互动频率", "Activity"), action: nil, keyEquivalent: "")
            freqParent.submenu = freqMenu
            companionsMenu.addItem(freqParent)

            companionsMenu.addItem(.separator())

            let interactItem = NSMenuItem(
                title: tr("互动一下", "Play Together"),
                action: #selector(triggerDuoInteractionNow),
                keyEquivalent: ""
            )
            interactItem.target = self
            companionsMenu.addItem(interactItem)
        }

        let companionsParent = NSMenuItem(title: tr("伙伴", "Companions"), action: nil, keyEquivalent: "")
        companionsParent.submenu = companionsMenu

        // MARK: Shared Submenu 2 — 外观 / Appearance
        let appearanceMenu = NSMenu()
        let roleEyes: [EyeColorTheme] = [.wuhuaEmerald, .emeraldSilver, .oliveMeadow, .neonChartreuse, .siameseBlue]
        let generalEyes: [EyeColorTheme] = [.warmAmber, .iceCyan, .referenceHazel]

        func eyeTitle(_ eye: EyeColorTheme) -> String {
            switch eye {
            case .wuhuaEmerald:   return tr("五花湖水绿", "Wuhua Emerald")
            case .emeraldSilver:  return tr("Milkee 雾灰青", "Milkee Sage")
            case .oliveMeadow:    return tr("抹茶橄榄绿", "Matcha Olive")
            case .neonChartreuse: return tr("荧光黄绿", "Neon Chartreuse")
            case .siameseBlue:    return tr("暹罗冰蓝", "Siamese Blue")
            case .warmAmber:      return tr("琥珀金", "Warm Amber")
            case .iceCyan:        return tr("冰晶浅蓝", "Ice Cyan")
            case .referenceHazel: return tr("淡金青绿", "Golden Hazel")
            }
        }

        func populateEyeItems(into targetMenu: NSMenu, selected: EyeColorTheme, action: Selector) {
            for eye in roleEyes {
                let item = NSMenuItem(title: eyeTitle(eye), action: action, keyEquivalent: "")
                item.target = self
                item.representedObject = eye.rawValue
                item.state = (selected == eye) ? .on : .off
                targetMenu.addItem(item)
            }
            targetMenu.addItem(.separator())
            for eye in generalEyes {
                let item = NSMenuItem(title: eyeTitle(eye), action: action, keyEquivalent: "")
                item.target = self
                item.representedObject = eye.rawValue
                item.state = (selected == eye) ? .on : .off
                targetMenu.addItem(item)
            }
        }

        if !settings.duoMode {
            let eyeMenu = NSMenu()
            populateEyeItems(into: eyeMenu, selected: settings.eyeTheme, action: #selector(selectEyeTheme(_:)))
            let eyeParent = NSMenuItem(title: tr("瞳色", "Eye Color"), action: nil, keyEquivalent: "")
            eyeParent.submenu = eyeMenu
            appearanceMenu.addItem(eyeParent)
        } else {
            let leftEyeMenu = NSMenu()
            populateEyeItems(into: leftEyeMenu, selected: settings.eyeTheme, action: #selector(selectEyeTheme(_:)))
            let leftEyeParent = NSMenuItem(title: tr("左瞳色", "Left Eye Color"), action: nil, keyEquivalent: "")
            leftEyeParent.submenu = leftEyeMenu
            appearanceMenu.addItem(leftEyeParent)

            let rightEyeMenu = NSMenu()
            populateEyeItems(into: rightEyeMenu, selected: settings.partnerEyeTheme, action: #selector(selectPartnerEyeTheme(_:)))
            let rightEyeParent = NSMenuItem(title: tr("右瞳色", "Right Eye Color"), action: nil, keyEquivalent: "")
            rightEyeParent.submenu = rightEyeMenu
            appearanceMenu.addItem(rightEyeParent)
        }

        let kbMenu = NSMenu()
        for theme in KeyboardTheme.allCases {
            let kbTitle: String
            switch theme {
            case .classicMilk:    kbTitle = tr("奶白", "Milk White")
            case .midnightHacker: kbTitle = tr("暗夜黑", "Midnight Black")
            case .retroCream:     kbTitle = tr("奶油灰", "Cream Gray")
            }
            let item = NSMenuItem(title: kbTitle, action: #selector(selectKeyboardTheme(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = theme.rawValue
            item.state = (settings.keyboardTheme == theme) ? .on : .off
            kbMenu.addItem(item)
        }
        let kbParent = NSMenuItem(title: tr("键盘配色", "Keyboard"), action: nil, keyEquivalent: "")
        kbParent.submenu = kbMenu
        appearanceMenu.addItem(kbParent)

        appearanceMenu.addItem(.separator())

        let legendsItem = NSMenuItem(title: tr("键帽字符", "Keycap Legends"), action: #selector(toggleKeyLegends), keyEquivalent: "")
        legendsItem.target = self
        legendsItem.state = settings.showKeyLegends ? .on : .off
        appearanceMenu.addItem(legendsItem)

        let badgesItem = NSMenuItem(title: tr("按键气泡", "Key Badges"), action: #selector(toggleKeyBadges), keyEquivalent: "")
        badgesItem.target = self
        badgesItem.state = settings.showKeyBadges ? .on : .off
        appearanceMenu.addItem(badgesItem)

        let headphonesItem = NSMenuItem(title: tr("听歌耳机", "Music Headphones"), action: #selector(toggleMusicHeadphones), keyEquivalent: "")
        headphonesItem.target = self
        headphonesItem.state = settings.musicHeadphones ? .on : .off
        appearanceMenu.addItem(headphonesItem)

        let marqueeMenu = NSMenu()
        let marqueeOffItem = NSMenuItem(title: tr("关闭", "Off"), action: #selector(disableKeyboardMarquee), keyEquivalent: "")
        marqueeOffItem.target = self
        marqueeOffItem.state = !settings.keyboardMarquee ? .on : .off
        marqueeMenu.addItem(marqueeOffItem)
        marqueeMenu.addItem(.separator())

        let marqueeOptions: [(KeyboardMarqueeMode, String, String)] = [
            (.sweep, "扫光", "Sweep"),
            (.loop, "循环", "Loop"),
            (.ripple, "波纹", "Ripple"),
            (.all, "轮播", "Cycle All")
        ]
        for (mode, zhTitle, enTitle) in marqueeOptions {
            let item = NSMenuItem(title: tr(zhTitle, enTitle), action: #selector(selectKeyboardMarqueeMode(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = mode.rawValue
            item.state = (settings.keyboardMarquee && settings.marqueeMode == mode) ? .on : .off
            marqueeMenu.addItem(item)
        }
        let marqueeParent = NSMenuItem(title: tr("键盘流光", "Keyboard RGB"), action: nil, keyEquivalent: "")
        marqueeParent.submenu = marqueeMenu
        appearanceMenu.addItem(marqueeParent)

        let appearanceParent = NSMenuItem(title: tr("外观", "Appearance"), action: nil, keyEquivalent: "")
        appearanceParent.submenu = appearanceMenu

        // MARK: Shared Submenu 3 — 窗口 / Window
        let windowMenu = NSMenu()

        let winEditItem = NSMenuItem(
            title: tr("缩放与翻转", "Resize & Flip"),
            action: #selector(toggleEditMode),
            keyEquivalent: ""
        )
        winEditItem.target = self
        winEditItem.state = settings.isEditMode ? .on : .off
        windowMenu.addItem(winEditItem)

        let scaleMenu = NSMenu()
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
            scaleMenu.addItem(item)
        }
        let scaleParent = NSMenuItem(title: tr("缩放比例", "Scale"), action: nil, keyEquivalent: "")
        scaleParent.submenu = scaleMenu
        windowMenu.addItem(scaleParent)

        let opacityMenu = NSMenu()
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
            opacityMenu.addItem(item)
        }
        let opacityParent = NSMenuItem(title: tr("不透明度", "Opacity"), action: nil, keyEquivalent: "")
        opacityParent.submenu = opacityMenu
        windowMenu.addItem(opacityParent)

        let resetPosItem = NSMenuItem(
            title: tr("重置位置", "Reset Position"),
            action: #selector(resetPosition),
            keyEquivalent: ""
        )
        resetPosItem.target = self
        windowMenu.addItem(resetPosItem)

        windowMenu.addItem(.separator())

        let lockPosItem = NSMenuItem(
            title: tr("锁定位置", "Lock Position"),
            action: #selector(toggleLockPosition),
            keyEquivalent: ""
        )
        lockPosItem.target = self
        lockPosItem.state = settings.lockPosition ? .on : .off
        lockPosItem.toolTip = tr(
            "锁定后左键不拖动窗口，仍可摸头；按住 ⌥ 可临时拖动",
            "Prevents accidental dragging while keeping petting active; hold ⌥ to drag"
        )
        windowMenu.addItem(lockPosItem)

        let clickThroughItem = NSMenuItem(
            title: tr("鼠标穿透", "Click-Through"),
            action: #selector(toggleClickThrough),
            keyEquivalent: ""
        )
        clickThroughItem.target = self
        clickThroughItem.state = settings.fullClickThrough ? .on : .off
        clickThroughItem.toolTip = tr(
            "按住 ⌥ 可临时拖动或打开右键菜单",
            "Hold ⌥ to temporarily drag or open context menu"
        )
        windowMenu.addItem(clickThroughItem)

        let autoHideFsItem = NSMenuItem(
            title: tr("全屏时自动隐藏", "Hide in Fullscreen"),
            action: #selector(toggleAutoHideFullscreen),
            keyEquivalent: ""
        )
        autoHideFsItem.target = self
        autoHideFsItem.state = settings.autoHideFullscreen ? .on : .off
        windowMenu.addItem(autoHideFsItem)

        let windowParent = NSMenuItem(title: tr("窗口", "Window"), action: nil, keyEquivalent: "")
        windowParent.submenu = windowMenu

        // MARK: Top-Level Assembly (Context Menu vs Status Bar Menu)
        if isContextMenu {
            if settings.duoMode {
                let topPlayItem = NSMenuItem(
                    title: tr("互动一下", "Play Together"),
                    action: #selector(triggerDuoInteractionNow),
                    keyEquivalent: ""
                )
                topPlayItem.target = self
                menu.addItem(topPlayItem)
            }

            let topEditItem = NSMenuItem(
                title: tr("缩放与翻转", "Resize & Flip"),
                action: #selector(toggleEditMode),
                keyEquivalent: ""
            )
            topEditItem.target = self
            topEditItem.state = settings.isEditMode ? .on : .off
            menu.addItem(topEditItem)

            menu.addItem(.separator())
            menu.addItem(companionsParent)
            menu.addItem(appearanceParent)
            menu.addItem(windowParent)
            menu.addItem(.separator())

            let hideItem = NSMenuItem(
                title: isPetVisible ? tr("隐藏伙伴", "Hide Companion") : tr("显示伙伴", "Show Companion"),
                action: #selector(toggleVisibility),
                keyEquivalent: ""
            )
            hideItem.target = self
            menu.addItem(hideItem)

            return menu
        }

        // Status Bar Menu layout
        if status.needsAttention {
            let attentionTitle = (status == .needsRestart)
                ? tr("⚠️ 重启以恢复监听…", "⚠️ Restart to Restore Monitoring…")
                : tr("⚠️ 开启输入监控权限…", "⚠️ Enable Input Monitoring…")
            let attentionItem = NSMenuItem(
                title: attentionTitle,
                action: #selector(openInputMonitoringSettings),
                keyEquivalent: ""
            )
            attentionItem.target = self
            menu.addItem(attentionItem)
        } else {
            let statusTitle = en
                ? "Today \(engine.totalKeystrokesToday) keys · \(settings.totalPetCount) pets"
                : "今日 \(engine.totalKeystrokesToday) 键 · 摸头 \(settings.totalPetCount) 次"
            let statusRow = NSMenuItem(title: statusTitle, action: nil, keyEquivalent: "")
            statusRow.isEnabled = false
            menu.addItem(statusRow)
        }

        menu.addItem(.separator())
        menu.addItem(companionsParent)
        menu.addItem(appearanceParent)
        menu.addItem(windowParent)
        menu.addItem(.separator())

        let visItem = NSMenuItem(
            title: isPetVisible ? tr("隐藏伙伴", "Hide Companion") : tr("显示伙伴", "Show Companion"),
            action: #selector(toggleVisibility),
            keyEquivalent: ""
        )
        visItem.target = self
        menu.addItem(visItem)

        // 偏好设置 / Preferences submenu
        let prefMenu = NSMenu()

        let autoStartItem = NSMenuItem(
            title: tr("开机自启", "Launch at Login"),
            action: #selector(toggleAutoStart),
            keyEquivalent: ""
        )
        autoStartItem.target = self
        autoStartItem.state = isAutoStartEnabled() ? .on : .off
        prefMenu.addItem(autoStartItem)

        let langMenu = NSMenu()
        for (title, code) in [("简体中文", "zh"), ("English", "en")] {
            let item = NSMenuItem(title: title, action: #selector(selectLanguage(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = code
            item.state = (settings.language == code) ? .on : .off
            langMenu.addItem(item)
        }
        let langParent = NSMenuItem(title: tr("语言", "Language"), action: nil, keyEquivalent: "")
        langParent.submenu = langMenu
        prefMenu.addItem(langParent)

        let ecoItem = NSMenuItem(
            title: tr("省电模式", "Eco Mode"),
            action: #selector(toggleEcoMode),
            keyEquivalent: ""
        )
        ecoItem.target = self
        ecoItem.state = !settings.highFrameRate ? .on : .off
        ecoItem.toolTip = tr("限制活跃动画为 30 FPS", "Cap active animation at 30 FPS")
        prefMenu.addItem(ecoItem)

        if status.needsAttention {
            let resetTCCItem = NSMenuItem(
                title: tr("重置权限缓存", "Reset Permission Cache"),
                action: #selector(resetStaleTCCAndReauthorize),
                keyEquivalent: ""
            )
            resetTCCItem.target = self
            prefMenu.addItem(resetTCCItem)
        }

        prefMenu.addItem(.separator())

        let checkUpdatesItem = NSMenuItem(
            title: tr("检查更新…", "Check for Updates…"),
            action: #selector(checkForUpdates),
            keyEquivalent: ""
        )
        checkUpdatesItem.target = self
        prefMenu.addItem(checkUpdatesItem)

        let autoCheckUpdatesItem = NSMenuItem(
            title: tr("自动检查更新", "Auto-Check Updates"),
            action: #selector(toggleAutoCheckUpdates),
            keyEquivalent: ""
        )
        autoCheckUpdatesItem.target = self
        autoCheckUpdatesItem.state = settings.autoCheckUpdates ? .on : .off
        prefMenu.addItem(autoCheckUpdatesItem)

        let autoRestartItem = NSMenuItem(
            title: tr("更新后自动重启", "Auto-Restart on Update"),
            action: #selector(toggleAutoRestartOnUpdate),
            keyEquivalent: ""
        )
        autoRestartItem.target = self
        autoRestartItem.state = settings.autoRestartOnUpdate ? .on : .off
        prefMenu.addItem(autoRestartItem)

        prefMenu.addItem(.separator())

        let versionItem = NSMenuItem(
            title: tr("版本 \(currentAppVersion)", "Version \(currentAppVersion)"),
            action: nil,
            keyEquivalent: ""
        )
        versionItem.isEnabled = false
        prefMenu.addItem(versionItem)

        let prefParent = NSMenuItem(title: tr("偏好设置", "Preferences"), action: nil, keyEquivalent: "")
        prefParent.submenu = prefMenu
        menu.addItem(prefParent)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: tr("退出 kkPaw", "Quit kkPaw"),
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        quitItem.target = self
        quitItem.keyEquivalentModifierMask = [.command]
        menu.addItem(quitItem)

        let restartAlternateItem = NSMenuItem(
            title: tr("重启 kkPaw", "Restart kkPaw"),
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
            let en = CatSettings.shared.isEnglish
            let alert = NSAlert()
            alert.messageText = en ? "Authorized — Restart Required" : "已授权，监听启动失败"
            alert.informativeText = en
                ? "Please restart kkPaw to re-establish keyboard monitoring.\nApp path: \(Bundle.main.bundlePath)"
                : "请重启 kkPaw 以重新建立键盘监听。\n当前位置：\(Bundle.main.bundlePath)"
            alert.addButton(withTitle: en ? "Restart kkPaw" : "重启 kkPaw")
            alert.addButton(withTitle: en ? "Open Settings" : "打开输入监控")
            alert.addButton(withTitle: en ? "Cancel" : "取消")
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

        let pid = front.processIdentifier
        for w in list {
            guard let ownerPID = w[kCGWindowOwnerPID as String] as? pid_t, ownerPID == pid,
                  let layer = w[kCGWindowLayer as String] as? Int, layer == 0,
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
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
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
        CatSettings.shared.swapDuoBuddies()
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
        let size = NSSize(width: 18, height: 18)
        let img = NSImage(size: size, flipped: true) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.setFillColor(NSColor.black.cgColor)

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
