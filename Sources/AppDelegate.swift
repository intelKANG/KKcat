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
            case .idleSlow: return 1.0 / 12.0 // 12 Hz smooth breathing/tail sway when hands are off keyboard & mouse
            case .active30: return 1.0 / 30.0 // 30 FPS eco active
            case .active60: return 1.0 / 60.0 // 60 FPS silky-smooth active
            }
        }

        var tolerance: TimeInterval {
            switch self {
            case .paused:   return 0
            case .idleSlow: return 0.025      // macOS Timer Coalescing
            case .active30: return 0.003
            case .active60: return 0.0015
            }
        }
    }

    private var statusItem: NSStatusItem!
    private var overlayWindow: OverlayWindow!
    private var renderTimer: Timer?
    private var currentCadence: RenderCadence = .paused
    private var lastFrameTime: CFTimeInterval = CACurrentMediaTime()
    private var lastRenderStepTime: CFTimeInterval = 0
    private var activeHoldUntil: CFTimeInterval = 0
    private var lastFullscreenCheckTime: CFTimeInterval = 0
    private var fullscreenTransitionWorkItem: DispatchWorkItem?
    private var workspaceObservers: [NSObjectProtocol] = []

    private var hiddenByFullscreen = false
    private var isSystemAsleep = false
    private var isScreenAsleep = false
    private var isSessionActive = true
    private var lastDemoKeyTime: CFTimeInterval = 0
    private var isPetVisible = true
    private var isHandingOverToNewerCopy = false

    private var currentAppVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0.0"
    }

    private var isEnvironmentAsleep: Bool {
        isSystemAsleep || isScreenAsleep || !isSessionActive
    }

    private var isOBSBackgroundCapture: Bool {
        let s = CatSettings.shared
        return s.obsCaptureMode > 0 && s.obsHideDesktop
    }

    private var preferredActiveCadence: RenderCadence {
        CatSettings.shared.highFrameRate ? .active60 : .active30
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        if resolveDuplicateRunningCopies() { return }

        overlayWindow = OverlayWindow()
        overlayWindow.orderFrontRegardless()

        let catView = overlayWindow.catView
        catView.onRequestPermission = { [weak self] in
            self?.openInputMonitoringSettings()
        }
        catView.onRightClickMenu = { [weak self] event in
            guard let self else { return }
            let menu = self.buildMenu()
            NSMenu.popUpContextMenu(menu, with: event, for: self.overlayWindow.catView)
        }

        setupWorkspaceObservers()

        // Wire dual-layer InputEngine -> CatPhysics & event-driven scheduler wakeup
        let engine = InputEngine.shared
        engine.onKeyDown = { [weak self] key in
            let work = { [weak self] in
                guard let self else { return }
                self.overlayWindow.catView.physics.triggerKeyDown(key)
                self.wakeRenderLoopIfNeeded(forceActive: true)
            }
            if Thread.isMainThread { work() } else { DispatchQueue.main.async(execute: work) }
        }
        engine.onMouseClick = { [weak self] button, isDown in
            let work = { [weak self] in
                guard let self else { return }
                self.overlayWindow.catView.physics.triggerMouseClick(button: button, isDown: isDown)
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
        engine.onStatusChanged = { [weak self] _ in
            guard let self else { return }
            self.overlayWindow.catView.needsDisplay = true
            self.wakeRenderLoopIfNeeded(forceActive: true)
        }
        engine.start()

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

        if UserDefaults.standard.bool(forKey: "KKcat.AutoPromptListenEventOnce") {
            UserDefaults.standard.removeObject(forKey: "KKcat.AutoPromptListenEventOnce")
            if InputEngine.shared.status == .needsPermission {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    InputEngine.shared.requestPermissionsAndOpenSettings()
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

    // MARK: - Workspace Sleep / Space / App Observers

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
        if settings.autoHideFullscreen && !isOBSBackgroundCapture {
            let fs = Self.isOtherAppFullscreen()
            if fs != hiddenByFullscreen {
                hiddenByFullscreen = fs
                overlayWindow.alphaValue = fs ? 0.0 : 1.0
                if fs {
                    overlayWindow.ignoresMouseEvents = true
                    applyCadence(.paused)
                } else {
                    lastFrameTime = now
                    overlayWindow.catView.needsDisplay = true
                    if wakeOnUnhide {
                        wakeRenderLoopIfNeeded(forceActive: true)
                    }
                }
            }
        } else if hiddenByFullscreen {
            hiddenByFullscreen = false
            overlayWindow.alphaValue = 1.0
            lastFrameTime = now
            overlayWindow.catView.needsDisplay = true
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

        guard isPetVisible, !isEnvironmentAsleep, !(hiddenByFullscreen && !isOBSBackgroundCapture) else {
            applyCadence(.paused)
            return
        }

        let input = InputEngine.shared
        let lastDirectInput = max(input.lastKeyActivityTime, input.lastMouseClickTime, lastDemoKeyTime)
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
            lastFrameTime = wasPaused ? (now - (1.0 / 60.0)) : max(now - (1.0 / 12.0), prevFrameTime)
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
        if hiddenByFullscreen && !isOBSBackgroundCapture {
            applyCadence(.paused)
            return
        }

        let totalDt = max(0, min(CGFloat(now - lastFrameTime), 0.25))
        lastFrameTime = now
        lastRenderStepTime = now

        let view = overlayWindow.catView
        let physics = view.physics
        let windowFrame = overlayWindow.frame
        let wasBlinking = physics.isBlinking
        let wasYawning = physics.isYawning

        // Sub-step in <= 40ms increments so .idleSlow (125ms) advances real-time sleep/breathing accurately
        let maxStep: CGFloat = 1.0 / 25.0
        if totalDt <= maxStep {
            physics.step(dt: max(totalDt, 1.0 / 240.0), windowFrameInScreen: windowFrame)
        } else {
            var remaining = totalDt
            while remaining > 0.0001 {
                let chunk = min(remaining, maxStep)
                physics.step(dt: chunk, windowFrameInScreen: windowFrame)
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
        if !isPetVisible || isEnvironmentAsleep || (hiddenByFullscreen && !isOBSBackgroundCapture) {
            return .paused
        }

        let view = overlayWindow.catView
        let physics = view.physics
        let input = InputEngine.shared

        if physics.isDeeplySettled && !settings.isEditMode && !view.isDraggingOrResizing && now >= activeHoldUntil {
            return .paused
        }

        let lastDirectInput = max(input.lastKeyActivityTime, input.lastMouseClickTime, lastDemoKeyTime)
        // Promote to full 60 FPS whenever the cursor moves ANYWHERE on screen so 2.5D head/eye tracking is buttery smooth!
        let mouseMoving = (now - input.lastMouseMoveTime) < 0.55

        let isActive = now < activeHoldUntil
            || (now - lastDirectInput) < 1.15
            || mouseMoving
            || !input.activeKeys.isEmpty
            || input.leftMouseDown || input.rightMouseDown || input.otherMouseDown
            || view.isDraggingOrResizing
            || physics.isMarqueeAnimating
            || !physics.keyGlow.isEmpty || !physics.floatingKeycaps.isEmpty || !physics.sparkles.isEmpty
            || physics.petHeadIntensity > 0.02 || physics.petBodyIntensity > 0.02
            || physics.huntIntensity.value > 0.02 || physics.scruffDrag.value > 0.02
            || physics.angerIntensity.value > 0.02 || physics.dizzyIntensity.value > 0.02
            || (physics.lieIntensity.value - physics.lieIntensity.target) > 0.04
            || wasYawning || physics.isYawning
            || (physics.sleepiness < 0.95 && (wasBlinking || physics.isBlinking))

        return isActive ? preferredActiveCadence : .idleSlow
    }

    // MARK: - Menu Bar Icon & Menu

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = makeMenuBarCatIcon()
            button.toolTip = "KKcat 键盘桌宠"
        }
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        InputEngine.shared.rolloverDayIfNeeded()
        menu.removeAllItems()
        for item in buildMenu().items {
            item.menu?.removeItem(item)
            menu.addItem(item)
        }
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        let engine = InputEngine.shared
        let settings = CatSettings.shared
        let physics = overlayWindow.catView.physics
        let en = settings.isEnglish

        func tr(_ zh: String, _ eng: String) -> String { en ? eng : zh }

        // Status header
        let statusPrefix = engine.status.needsAttention ? "⚠️" : "🟢"
        let statusText: String
        if en {
            switch engine.status {
            case .fullHardware: statusText = "Hardware Input Active (HID + EventTap)"
            case .hidOnly: statusText = "Hardware HID Active"
            case .eventTapOnly: statusText = "Global EventTap Active"
            case .needsPermission: statusText = "Input Monitoring Permission Needed"
            case .needsRestart: statusText = "Authorized — Restart to Retry"
            }
        } else {
            statusText = engine.status.rawValue
        }
        let statusMenuItem = NSMenuItem(
            title: "\(statusPrefix) \(statusText)",
            action: engine.status.needsAttention ? #selector(openInputMonitoringSettings) : nil,
            keyEquivalent: ""
        )
        statusMenuItem.target = self
        menu.addItem(statusMenuItem)

        if engine.status == .needsPermission {
            let grantItem = NSMenuItem(
                title: tr("🔑 前往系统设置开启「输入监控」...", "🔑 Open Input Monitoring Settings..."),
                action: #selector(openInputMonitoringSettings),
                keyEquivalent: ""
            )
            grantItem.target = self
            menu.addItem(grantItem)

            let resetTCCItem = NSMenuItem(
                title: tr("🔄 已勾选仍提示？重置旧签名授权缓存...", "🔄 Already Checked? Reset Stale Signature Grant..."),
                action: #selector(resetStaleTCCAndReauthorize),
                keyEquivalent: ""
            )
            resetTCCItem.target = self
            menu.addItem(resetTCCItem)
        }

        // Live stats
        let statsTitle = en
            ? "⌨️ Today \(engine.totalKeystrokesToday)  ·  KPM \(engine.currentKPM)  ·  Pets \(physics.totalPetSessions)"
            : "⌨️ 今日击键 \(engine.totalKeystrokesToday)  ·  KPM \(engine.currentKPM)  ·  摸猫 \(physics.totalPetSessions) 次"
        let statsItem = NSMenuItem(title: statsTitle, action: nil, keyEquivalent: "")
        statsItem.isEnabled = false
        menu.addItem(statsItem)

        menu.addItem(.separator())

        // Visibility & Interactive modes
        let visItem = NSMenuItem(
            title: isPetVisible ? tr("隐藏桌宠", "Hide Pet") : tr("显示桌宠", "Show Pet"),
            action: #selector(toggleVisibility),
            keyEquivalent: ""
        )
        visItem.target = self
        menu.addItem(visItem)

        let clickThroughItem = NSMenuItem(
            title: tr("完全鼠标穿透 (按住 ⌥Option 可临时右键/拖动)", "Full Click-Through (Hold ⌥Option to Drag/Menu)"),
            action: #selector(toggleClickThrough),
            keyEquivalent: ""
        )
        clickThroughItem.target = self
        clickThroughItem.state = settings.fullClickThrough ? .on : .off
        menu.addItem(clickThroughItem)

        let fullscreenItem = NSMenuItem(
            title: tr("全屏游戏/应用置顶显示", "Always On Top Over Fullscreen"),
            action: #selector(toggleFullScreenOverlay),
            keyEquivalent: ""
        )
        fullscreenItem.target = self
        fullscreenItem.state = settings.fullScreenOverlay ? .on : .off
        menu.addItem(fullscreenItem)

        let autoHideFsItem = NSMenuItem(
            title: tr("全屏应用时自动隐藏", "Auto-Hide in Fullscreen Apps"),
            action: #selector(toggleAutoHideFullscreen),
            keyEquivalent: ""
        )
        autoHideFsItem.target = self
        autoHideFsItem.state = settings.autoHideFullscreen ? .on : .off
        menu.addItem(autoHideFsItem)

        let highFpsItem = NSMenuItem(
            title: tr("高帧率模式 (60 FPS)", "High Frame Rate (60 FPS)"),
            action: #selector(toggleHighFrameRate),
            keyEquivalent: ""
        )
        highFpsItem.target = self
        highFpsItem.state = settings.highFrameRate ? .on : .off
        highFpsItem.toolTip = tr("默认关闭（省电 30 FPS）；开启后活跃动画以 60 FPS 渲染", "Default off (Eco 30 FPS); enable for 60 FPS active animations")
        menu.addItem(highFpsItem)

        let autoStartItem = NSMenuItem(
            title: tr("开机自动启动", "Launch at Login"),
            action: #selector(toggleAutoStart),
            keyEquivalent: ""
        )
        autoStartItem.target = self
        autoStartItem.state = isAutoStartEnabled() ? .on : .off
        menu.addItem(autoStartItem)

        menu.addItem(.separator())

        // Features
        let badgesItem = NSMenuItem(
            title: tr("显示按键气泡 ([S] [W] [⇧])", "Show Key & Click Badges"),
            action: #selector(toggleKeyBadges),
            keyEquivalent: ""
        )
        badgesItem.target = self
        badgesItem.state = settings.showKeyBadges ? .on : .off
        menu.addItem(badgesItem)

        let legendsItem = NSMenuItem(
            title: tr("显示键盘字符", "Show Keycap Legends"),
            action: #selector(toggleKeyLegends),
            keyEquivalent: ""
        )
        legendsItem.target = self
        legendsItem.state = settings.showKeyLegends ? .on : .off
        menu.addItem(legendsItem)

        let marqueeItem = NSMenuItem(
            title: tr("键盘跑马灯流光", "Keyboard RGB Marquee"),
            action: #selector(toggleKeyboardMarquee),
            keyEquivalent: ""
        )
        marqueeItem.target = self
        marqueeItem.state = settings.keyboardMarquee ? .on : .off
        menu.addItem(marqueeItem)

        // OBS Live Capture Mode submenu
        let obsMenu = NSMenu()
        let obsModes: [(String, Int)] = [
            (tr("关闭（正常桌面悬浮）", "Off (Normal Overlay)"), 0),
            (tr("OBS 透明窗口捕获", "OBS Transparent Window Capture"), 1),
            (tr("OBS 绿幕模式 (#00FF00)", "OBS Green Screen (#00FF00)"), 2)
        ]
        for (title, mode) in obsModes {
            let item = NSMenuItem(title: title, action: #selector(selectOBSCaptureMode(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = NSNumber(value: mode)
            item.state = (settings.obsCaptureMode == mode) ? .on : .off
            obsMenu.addItem(item)
        }
        obsMenu.addItem(.separator())
        let obsHideItem = NSMenuItem(
            title: tr("后台捕获（隐藏桌面小猫，OBS仍正常捕获）", "Background Capture (Hide on Desktop)"),
            action: #selector(toggleOBSHideDesktop),
            keyEquivalent: ""
        )
        obsHideItem.target = self
        obsHideItem.state = settings.obsHideDesktop ? .on : .off
        obsHideItem.isEnabled = (settings.obsCaptureMode > 0)
        obsMenu.addItem(obsHideItem)
        let obsParent = NSMenuItem(title: tr("📺 直播捕获模式 (OBS)", "📺 OBS Live Capture Mode"), action: nil, keyEquivalent: "")
        obsParent.submenu = obsMenu
        menu.addItem(obsParent)

        menu.addItem(.separator())

        // Interactive resize & flip toggle (also triggered by double-clicking cat)
        let editItem = NSMenuItem(
            title: settings.isEditMode
                ? tr("✓ 完成调整大小与方向", "✓ Finish Resize & Flip")
                : tr("调整大小与方向 (双击小猫)", "Resize & Flip (Double-Click Cat)"),
            action: #selector(toggleEditMode),
            keyEquivalent: ""
        )
        editItem.target = self
        editItem.state = settings.isEditMode ? .on : .off
        menu.addItem(editItem)

        // Cat coat submenu
        let coatMenu = NSMenu()
        for coat in CatCoatTheme.allCases {
            let coatTitle: String
            if en {
                switch coat {
                case .silverWuhua: coatTitle = "Silver Shaded - Wuhua"
                case .silverShaded: coatTitle = "Silver Shaded - Milkee"
                case .tabbyMittens: coatTitle = "Tabby w/ Mittens - Matcha"
                case .classicBlack: coatTitle = "Classic Black Cat"
                case .siamese: coatTitle = "Siamese Cat"
                case .shorthair: coatTitle = "Silver Tabby Shorthair"
                case .orangeWhite: coatTitle = "Orange & White Cat"
                }
            } else {
                coatTitle = coat.rawValue
            }
            let item = NSMenuItem(title: coatTitle, action: #selector(selectCoatTheme(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = coat.rawValue
            item.state = settings.coatTheme == coat ? .on : .off
            coatMenu.addItem(item)
        }
        let coatParent = NSMenuItem(title: tr("猫咪皮肤 🐱", "Cat Skin 🐱"), action: nil, keyEquivalent: "")
        coatParent.submenu = coatMenu
        menu.addItem(coatParent)

        // Keyboard Theme submenu
        let kbMenu = NSMenu()
        for theme in KeyboardTheme.allCases {
            let kbTitle: String
            if en {
                switch theme {
                case .classicMilk: kbTitle = "Classic Milk White"
                case .midnightHacker: kbTitle = "Midnight Hacker Black"
                case .retroCream: kbTitle = "Retro Cream Gray"
                }
            } else {
                kbTitle = theme.rawValue
            }
            let item = NSMenuItem(title: kbTitle, action: #selector(selectKeyboardTheme(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = theme.rawValue
            item.state = settings.keyboardTheme == theme ? .on : .off
            kbMenu.addItem(item)
        }
        let kbParent = NSMenuItem(title: tr("键盘配色", "Keyboard Theme"), action: nil, keyEquivalent: "")
        kbParent.submenu = kbMenu
        menu.addItem(kbParent)

        // Eye Color submenu
        let eyeMenu = NSMenu()
        for eye in EyeColorTheme.allCases {
            let eyeTitle: String
            if en {
                switch eye {
                case .wuhuaEmerald: eyeTitle = "Wuhua Boba Sea-Emerald"
                case .emeraldSilver: eyeTitle = "Milkee Sage-Olive Green"
                case .oliveMeadow: eyeTitle = "Matcha Olive Green"
                case .neonChartreuse: eyeTitle = "Neon Chartreuse"
                case .siameseBlue: eyeTitle = "Siamese Ice Blue"
                case .warmAmber: eyeTitle = "Warm Amber"
                case .iceCyan: eyeTitle = "Ice Cyan"
                case .softAmber: eyeTitle = "Soft Amber"
                case .referenceHazel: eyeTitle = "Golden Hazel"
                }
            } else {
                eyeTitle = eye.rawValue
            }
            let item = NSMenuItem(title: eyeTitle, action: #selector(selectEyeTheme(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = eye.rawValue
            item.state = settings.eyeTheme == eye ? .on : .off
            eyeMenu.addItem(item)
        }
        let eyeParent = NSMenuItem(title: tr("瞳色切换", "Eye Color"), action: nil, keyEquivalent: "")
        eyeParent.submenu = eyeMenu
        menu.addItem(eyeParent)

        // Language submenu
        let langMenu = NSMenu()
        for (title, code) in [("简体中文", "zh"), ("English", "en")] {
            let item = NSMenuItem(title: title, action: #selector(selectLanguage(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = code
            item.state = (settings.language == code) ? .on : .off
            langMenu.addItem(item)
        }
        let langParent = NSMenuItem(title: "🌐 语言 / Language", action: nil, keyEquivalent: "")
        langParent.submenu = langMenu
        menu.addItem(langParent)

        menu.addItem(.separator())

        let versionItem = NSMenuItem(title: "KKcat v\(currentAppVersion)", action: nil, keyEquivalent: "")
        versionItem.isEnabled = false
        menu.addItem(versionItem)

        let relaunchItem = NSMenuItem(
            title: tr("重启 KKcat (授权后刷新)", "Restart KKcat"),
            action: #selector(relaunchApp),
            keyEquivalent: ""
        )
        relaunchItem.target = self
        menu.addItem(relaunchItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: tr("退出 KKcat", "Quit KKcat"),
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        return menu
    }

    // MARK: - Actions

    @objc private func openInputMonitoringSettings() {
        if InputEngine.shared.status == .needsRestart {
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.messageText = "已授权，键盘监听启动失败"
            alert.informativeText = "请重启 KKcat，让系统重新建立键盘监听。\n当前程序位置：\(Bundle.main.bundlePath)"
            alert.addButton(withTitle: "重启 KKcat")
            alert.addButton(withTitle: "打开输入监控")
            alert.addButton(withTitle: "取消")
            let response = alert.runModal()
            if response == .alertFirstButtonReturn {
                relaunchApp()
                return
            }
            if response != .alertSecondButtonReturn { return }
        } else if InputEngine.shared.permissionRequestCount >= 1 {
            NSApp.activate(ignoringOtherApps: true)
            let en = CatSettings.shared.isEnglish
            let alert = NSAlert()
            alert.messageText = en
                ? "Input Monitoring Still Locked"
                : "仍未获取到「输入监控」权限"
            alert.informativeText = en
                ? "If KKcat is already toggled ON in System Settings -> Input Monitoring, macOS may be holding an older certificate record. Click 'Reset & Re-authorize' to clear the stale record and re-bind cleanly, or 'Restart KKcat' if you just turned the switch on."
                : "如果系统设置「隐私与安全性 -> 输入监控」里 KKcat 已经是开启状态，说明系统缓存了旧版开发证书的签名指纹（仅开关按钮不会刷新证书指纹）。\n\n点击「重置旧授权并重新绑定」即可一键清除旧指纹并重新弹窗绑定；若您刚刚才打开开关，点击「重启 KKcat」即可生效。"
            alert.addButton(withTitle: en ? "Reset & Re-authorize" : "重置旧授权并重新绑定")
            alert.addButton(withTitle: en ? "Restart KKcat" : "重启 KKcat")
            alert.addButton(withTitle: en ? "Open Settings Only" : "仅打开系统设置")
            alert.addButton(withTitle: en ? "Cancel" : "取消")
            let resp = alert.runModal()
            if resp == .alertFirstButtonReturn {
                performTCCResetAndRelaunch()
                return
            } else if resp == .alertSecondButtonReturn {
                relaunchApp()
                return
            } else if resp != .alertThirdButtonReturn {
                return
            }
        }
        InputEngine.shared.requestPermissionsAndOpenSettings()
    }

    @objc private func resetStaleTCCAndReauthorize() {
        performTCCResetAndRelaunch()
    }

    private func performTCCResetAndRelaunch() {
        _ = InputEngine.shared.resetStaleTCCPermission()
        UserDefaults.standard.set(true, forKey: "KKcat.AutoPromptListenEventOnce")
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
            lastFrameTime = CACurrentMediaTime()
            overlayWindow.catView.needsDisplay = true
            overlayWindow.orderFrontRegardless()
            wakeRenderLoopIfNeeded(forceActive: true)
        } else {
            applyCadence(.paused)
            overlayWindow.orderOut(nil)
        }
    }

    @objc private func toggleClickThrough() {
        CatSettings.shared.fullClickThrough.toggle()
        overlayWindow.catView.updateHoverAndClickThrough()
    }

    @objc private func toggleFullScreenOverlay() {
        CatSettings.shared.fullScreenOverlay.toggle()
        overlayWindow.applyWindowLevelAndBehavior()
    }

    @objc private func toggleHighFrameRate() {
        CatSettings.shared.highFrameRate.toggle()
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    // MARK: - Launch at Login (macOS LaunchAgent)

    private var launchAgentsDirectoryURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents", isDirectory: true)
    }

    private var launchAgentURL: URL {
        launchAgentsDirectoryURL.appendingPathComponent("com.kang.kkcat.plist")
    }

    private var legacyLaunchAgentURL: URL {
        launchAgentsDirectoryURL.appendingPathComponent("com.chanke.kurocat.plist")
    }

    private func isAutoStartEnabled() -> Bool {
        let fm = FileManager.default
        return fm.fileExists(atPath: launchAgentURL.path) || fm.fileExists(atPath: legacyLaunchAgentURL.path)
    }

    @discardableResult
    private func setAutoStartEnabled(_ enable: Bool) -> Bool {
        let fm = FileManager.default
        let url = launchAgentURL
        let legacyURL = legacyLaunchAgentURL
        if fm.fileExists(atPath: legacyURL.path) {
            try? fm.removeItem(at: legacyURL)
        }
        if enable {
            do {
                try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                let appPath = Bundle.main.bundlePath
                let plist: [String: Any] = [
                    "Label": "com.kang.kkcat",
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

    @objc private func toggleMouseBadges() {
        CatSettings.shared.showMouseBadges.toggle()
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func toggleKeyLegends() {
        CatSettings.shared.showKeyLegends.toggle()
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func toggleFootEgg() {
        CatSettings.shared.footEasterEgg.toggle()
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func toggleTailEgg() {
        CatSettings.shared.tailEasterEgg.toggle()
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func toggleKeyboardMarquee() {
        CatSettings.shared.keyboardMarquee.toggle()
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func togglePetInteraction() {
        CatSettings.shared.petInteraction.toggle()
    }

    @objc private func selectOBSCaptureMode(_ sender: NSMenuItem) {
        guard let num = sender.representedObject as? NSNumber else { return }
        CatSettings.shared.obsCaptureMode = num.intValue
        if num.intValue == 0 {
            CatSettings.shared.obsHideDesktop = false
        }
        overlayWindow.applyOBSMode()
        refreshFullscreenAutoHide(now: CACurrentMediaTime(), wakeOnUnhide: false)
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func toggleOBSHideDesktop() {
        CatSettings.shared.obsHideDesktop.toggle()
        overlayWindow.applyOBSMode()
        refreshFullscreenAutoHide(now: CACurrentMediaTime(), wakeOnUnhide: false)
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func toggleAutoHideFullscreen() {
        CatSettings.shared.autoHideFullscreen.toggle()
        refreshFullscreenAutoHide(now: CACurrentMediaTime(), wakeOnUnhide: false)
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    private static func isOtherAppFullscreen() -> Bool {
        guard let front = NSWorkspace.shared.frontmostApplication,
              front.processIdentifier != ProcessInfo.processInfo.processIdentifier,
              front.bundleIdentifier != "com.apple.finder" else {
            return false
        }
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return false
        }
        let pid = front.processIdentifier
        let screens = NSScreen.screens
        for w in list {
            guard let ownerPID = w[kCGWindowOwnerPID as String] as? pid_t, ownerPID == pid,
                  let layer = w[kCGWindowLayer as String] as? Int, layer == 0,
                  let boundsDict = w[kCGWindowBounds as String] as? [String: Any],
                  let rect = CGRect(dictionaryRepresentation: boundsDict as CFDictionary) else { continue }
            for screen in screens {
                if rect.width >= screen.frame.width - 2 && rect.height >= screen.frame.height - 2 {
                    return true
                }
            }
        }
        return false
    }

    @objc private func toggleEditMode() {
        CatSettings.shared.isEditMode.toggle()
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectLanguage(_ sender: NSMenuItem) {
        guard let code = sender.representedObject as? String else { return }
        CatSettings.shared.language = code
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectScale(_ sender: NSMenuItem) {
        guard let num = sender.representedObject as? NSNumber else { return }
        overlayWindow.applyScale(CGFloat(num.doubleValue))
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectCoatTheme(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let coat = CatCoatTheme(rawValue: raw) else { return }
        CatSettings.shared.coatTheme = coat
        switch coat {
        case .silverWuhua:
            CatSettings.shared.eyeTheme = .wuhuaEmerald
        case .silverShaded:
            CatSettings.shared.eyeTheme = .emeraldSilver
        case .tabbyMittens:
            CatSettings.shared.eyeTheme = .oliveMeadow
        case .classicBlack:
            CatSettings.shared.eyeTheme = .neonChartreuse
        case .siamese:
            CatSettings.shared.eyeTheme = .siameseBlue
        case .shorthair:
            CatSettings.shared.eyeTheme = .referenceHazel
        case .orangeWhite:
            CatSettings.shared.eyeTheme = .warmAmber
        }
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

    @objc private func resetPosition() {
        overlayWindow.resetPosition()
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func runDemoBurst() {
        let keys: [PhysicalKey] = [.w, .a, .s, .d, .f, .j, .o, .e, .space, .leftShift]
        for (idx, k) in keys.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(idx) * 0.13) { [weak self] in
                guard let self else { return }
                let now = CACurrentMediaTime()
                self.lastDemoKeyTime = now
                self.overlayWindow.catView.physics.triggerKeyDown(k, at: now)
                self.wakeRenderLoopIfNeeded(forceActive: true)
            }
        }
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
