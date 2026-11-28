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
    private var permissionGuideWindow: PermissionGuideWindow?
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
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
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
        if !isPetVisible || isEnvironmentAsleep || (hiddenByFullscreen && !isOBSBackgroundCapture) {
            return .paused
        }

        let view = overlayWindow.catView
        let duo = view.duoEngine
        let physics = duo.leftPhysics
        let partner = duo.rightPhysics
        let input = InputEngine.shared

        if duo.isDeeplySettled && !settings.isEditMode && !view.isDraggingOrResizing && now >= activeHoldUntil {
            return .paused
        }

        let lastDirectInput = max(input.lastKeyActivityTime, input.lastMouseClickTime, lastDemoKeyTime)
        // Promote to full 60 FPS whenever the cursor moves ANYWHERE on screen so 2.5D head/eye tracking is buttery smooth!
        let mouseMoving = (now - input.lastMouseMoveTime) < 0.55

        let partnerActive = settings.duoMode && (
            !partner.sparkles.isEmpty
            || partner.petHeadIntensity > 0.02 || partner.petBodyIntensity > 0.02
            || partner.huntIntensity.value > 0.02 || partner.scruffDrag.value > 0.02
            || partner.angerIntensity.value > 0.02 || partner.dizzyIntensity.value > 0.02
            || abs(partner.lieIntensity.value - partner.lieIntensity.target) > 0.04
            || partner.isYawning
            || (partner.sleepiness < 0.95 && partner.isBlinking)
        )

        let isActive = now < activeHoldUntil
            || (now - lastDirectInput) < 1.15
            || mouseMoving
            || !input.activeKeys.isEmpty
            || input.leftMouseDown || input.rightMouseDown || input.otherMouseDown
            || view.isDraggingOrResizing
            || duo.isInteractionActive
            || partnerActive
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
            button.toolTip = "kkPaw"
        }
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        for item in buildMenu().items {
            item.menu?.removeItem(item)
            menu.addItem(item)
        }
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        let engine = InputEngine.shared
        engine.rolloverDayIfNeeded()
        let status = engine.status
        let settings = CatSettings.shared
        let physics = overlayWindow.catView.physics
        let en = settings.isEnglish

        func tr(_ zh: String, _ eng: String) -> String { en ? eng : zh }

        // Top status block (single source of truth from InputEngine.shared.status)
        if status.needsAttention {
            let attentionTitle = status == .needsRestart
                ? tr("⚠️ 重启以恢复监听...", "⚠️ Restart to Enable Monitoring...")
                : tr("⚠️ 开启「输入监控」权限...", "⚠️ Enable Input Monitoring...")
            let attentionItem = NSMenuItem(
                title: attentionTitle,
                action: #selector(openInputMonitoringSettings),
                keyEquivalent: ""
            )
            attentionItem.target = self
            menu.addItem(attentionItem)
        } else {
            let statusTitle = en
                ? "🟢 Active · \(engine.totalKeystrokesToday) keys · \(physics.totalPetSessions) pets"
                : "🟢 监听中 · 今日 \(engine.totalKeystrokesToday) 键 · 摸 \(physics.totalPetSessions) 次"
            let statusItem = NSMenuItem(title: statusTitle, action: nil, keyEquivalent: "")
            statusItem.isEnabled = false
            menu.addItem(statusItem)
        }

        menu.addItem(.separator())

        // 1. 选择伙伴 🐾
        let coatMenu = NSMenu()
        let featuredCoats: [CatCoatTheme] = [.silverWuhua, .silverShaded, .tabbyMittens]
        let classicCoats: [CatCoatTheme] = [.classicBlack, .siamese, .shorthair, .orangeWhite]

        func coatTitle(_ coat: CatCoatTheme) -> String {
            switch coat {
            case .silverWuhua:  return tr("银渐层-五花", "Silver Shaded - Wuhua")
            case .silverShaded: return tr("银渐层-Milkee", "Silver Shaded - Milkee")
            case .tabbyMittens: return tr("狸花猫-抹茶", "Tabby - Matcha")
            case .classicBlack: return tr("经典小黑猫", "Classic Black")
            case .siamese:      return tr("挖煤暹罗猫", "Siamese")
            case .shorthair:    return tr("美短银虎斑", "Silver Tabby")
            case .orangeWhite:  return tr("橘白猫", "Orange & White")
            }
        }

        func populateCoatItems(into targetMenu: NSMenu, selected: CatCoatTheme, action: Selector) {
            for coat in featuredCoats {
                let item = NSMenuItem(title: coatTitle(coat), action: action, keyEquivalent: "")
                item.target = self
                item.representedObject = coat.rawValue
                item.state = selected == coat ? .on : .off
                targetMenu.addItem(item)
            }
            targetMenu.addItem(.separator())
            for coat in classicCoats {
                let item = NSMenuItem(title: coatTitle(coat), action: action, keyEquivalent: "")
                item.target = self
                item.representedObject = coat.rawValue
                item.state = selected == coat ? .on : .off
                targetMenu.addItem(item)
            }
        }

        let duoToggleItem = NSMenuItem(
            title: tr("搭档模式（两位贴贴合拍）", "Duo Mode (Snuggle & Co-Type)"),
            action: #selector(toggleDuoMode),
            keyEquivalent: ""
        )
        duoToggleItem.target = self
        duoToggleItem.state = settings.duoMode ? .on : .off
        coatMenu.addItem(duoToggleItem)
        coatMenu.addItem(.separator())

        if !settings.duoMode {
            populateCoatItems(into: coatMenu, selected: settings.coatTheme, action: #selector(selectCoatTheme(_:)))
        } else {
            let leftMenu = NSMenu()
            populateCoatItems(into: leftMenu, selected: settings.coatTheme, action: #selector(selectCoatTheme(_:)))
            let leftParent = NSMenuItem(title: tr("左伙伴", "Left Buddy"), action: nil, keyEquivalent: "")
            leftParent.submenu = leftMenu
            coatMenu.addItem(leftParent)

            let rightMenu = NSMenu()
            populateCoatItems(into: rightMenu, selected: settings.partnerCoatTheme, action: #selector(selectPartnerCoatTheme(_:)))
            let rightParent = NSMenuItem(title: tr("右伙伴", "Right Buddy"), action: nil, keyEquivalent: "")
            rightParent.submenu = rightMenu
            coatMenu.addItem(rightParent)

            coatMenu.addItem(.separator())

            let interactItem = NSMenuItem(
                title: tr("逗它们玩耍 / 打闹 ✨", "Play / Tussle Now ✨"),
                action: #selector(triggerDuoInteractionNow),
                keyEquivalent: ""
            )
            interactItem.target = self
            coatMenu.addItem(interactItem)
        }

        let coatParent = NSMenuItem(title: tr("选择伙伴 🐾", "Buddies 🐾"), action: nil, keyEquivalent: "")
        coatParent.submenu = coatMenu
        menu.addItem(coatParent)

        // 2. 外观设置
        let appearanceMenu = NSMenu()

        let eyeMenu = NSMenu()
        for eye in EyeColorTheme.allCases {
            let eyeTitle: String
            switch eye {
            case .wuhuaEmerald:   eyeTitle = tr("五花湖水绿", "Wuhua Emerald")
            case .emeraldSilver:  eyeTitle = tr("Milkee 雾灰青", "Milkee Sage")
            case .oliveMeadow:    eyeTitle = tr("抹茶橄榄绿", "Matcha Olive")
            case .neonChartreuse: eyeTitle = tr("荧光黄绿", "Neon Chartreuse")
            case .siameseBlue:    eyeTitle = tr("暹罗冰蓝", "Siamese Blue")
            case .warmAmber:      eyeTitle = tr("琥珀金", "Warm Amber")
            case .iceCyan:        eyeTitle = tr("冰晶浅蓝", "Ice Cyan")
            case .softAmber:      eyeTitle = tr("柔和琥珀", "Soft Amber")
            case .referenceHazel: eyeTitle = tr("淡金青绿", "Golden Hazel")
            }
            let item = NSMenuItem(title: eyeTitle, action: #selector(selectEyeTheme(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = eye.rawValue
            item.state = settings.eyeTheme == eye ? .on : .off
            eyeMenu.addItem(item)
        }
        let eyeParent = NSMenuItem(title: tr("瞳色", "Eye Color"), action: nil, keyEquivalent: "")
        eyeParent.submenu = eyeMenu
        appearanceMenu.addItem(eyeParent)

        let kbMenu = NSMenu()
        for theme in KeyboardTheme.allCases {
            let kbTitle: String
            switch theme {
            case .classicMilk:    kbTitle = tr("经典奶白", "Classic Milk")
            case .midnightHacker: kbTitle = tr("暗夜黑", "Midnight Black")
            case .retroCream:     kbTitle = tr("复古奶油灰", "Retro Cream")
            }
            let item = NSMenuItem(title: kbTitle, action: #selector(selectKeyboardTheme(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = theme.rawValue
            item.state = settings.keyboardTheme == theme ? .on : .off
            kbMenu.addItem(item)
        }
        let kbParent = NSMenuItem(title: tr("键盘配色", "Keyboard Theme"), action: nil, keyEquivalent: "")
        kbParent.submenu = kbMenu
        appearanceMenu.addItem(kbParent)

        appearanceMenu.addItem(.separator())

        let legendsItem = NSMenuItem(title: tr("显示键盘字符", "Keycap Legends"), action: #selector(toggleKeyLegends), keyEquivalent: "")
        legendsItem.target = self
        legendsItem.state = settings.showKeyLegends ? .on : .off
        appearanceMenu.addItem(legendsItem)

        let badgesItem = NSMenuItem(title: tr("显示按键气泡", "Key Badges"), action: #selector(toggleKeyBadges), keyEquivalent: "")
        badgesItem.target = self
        badgesItem.state = settings.showKeyBadges ? .on : .off
        appearanceMenu.addItem(badgesItem)

        let marqueeItem = NSMenuItem(title: tr("键盘流光", "Keyboard RGB"), action: #selector(toggleKeyboardMarquee), keyEquivalent: "")
        marqueeItem.target = self
        marqueeItem.state = settings.keyboardMarquee ? .on : .off
        appearanceMenu.addItem(marqueeItem)

        appearanceMenu.addItem(.separator())

        let editItem = NSMenuItem(
            title: settings.isEditMode
                ? tr("✓ 完成调整", "✓ Done Resizing")
                : tr("调整大小与方向 (双击)", "Resize & Flip (Double-Click)"),
            action: #selector(toggleEditMode),
            keyEquivalent: ""
        )
        editItem.target = self
        editItem.state = settings.isEditMode ? .on : .off
        appearanceMenu.addItem(editItem)

        let appearanceParent = NSMenuItem(title: tr("外观设置", "Appearance"), action: nil, keyEquivalent: "")
        appearanceParent.submenu = appearanceMenu
        menu.addItem(appearanceParent)

        // 3. 窗口与显示
        let windowMenu = NSMenu()

        let visItem = NSMenuItem(
            title: isPetVisible ? tr("隐藏伙伴", "Hide Pet") : tr("显示伙伴", "Show Pet"),
            action: #selector(toggleVisibility),
            keyEquivalent: ""
        )
        visItem.target = self
        windowMenu.addItem(visItem)

        let clickThroughItem = NSMenuItem(
            title: tr("鼠标穿透 (按住 ⌥ 可拖动)", "Click-Through (Hold ⌥ to Drag)"),
            action: #selector(toggleClickThrough),
            keyEquivalent: ""
        )
        clickThroughItem.target = self
        clickThroughItem.state = settings.fullClickThrough ? .on : .off
        windowMenu.addItem(clickThroughItem)

        let fullscreenItem = NSMenuItem(
            title: tr("全屏置顶", "Stay Above Fullscreen"),
            action: #selector(toggleFullScreenOverlay),
            keyEquivalent: ""
        )
        fullscreenItem.target = self
        fullscreenItem.state = settings.fullScreenOverlay ? .on : .off
        windowMenu.addItem(fullscreenItem)

        let autoHideFsItem = NSMenuItem(
            title: tr("全屏自动隐藏", "Auto-Hide in Fullscreen"),
            action: #selector(toggleAutoHideFullscreen),
            keyEquivalent: ""
        )
        autoHideFsItem.target = self
        autoHideFsItem.state = settings.autoHideFullscreen ? .on : .off
        windowMenu.addItem(autoHideFsItem)

        let highFpsItem = NSMenuItem(
            title: tr("60 FPS 高帧率", "60 FPS Mode"),
            action: #selector(toggleHighFrameRate),
            keyEquivalent: ""
        )
        highFpsItem.target = self
        highFpsItem.state = settings.highFrameRate ? .on : .off
        highFpsItem.toolTip = tr("默认 30 FPS 省电模式", "Defaults to 30 FPS eco mode")
        windowMenu.addItem(highFpsItem)

        windowMenu.addItem(.separator())

        let obsMenu = NSMenu()
        let obsModes: [(String, Int)] = [
            (tr("关闭", "Off"), 0),
            (tr("透明窗口", "Transparent Window"), 1),
            (tr("绿幕 (#00FF00)", "Green Screen (#00FF00)"), 2)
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
            title: tr("后台捕获（隐藏桌面）", "Background Capture (Hide Desktop)"),
            action: #selector(toggleOBSHideDesktop),
            keyEquivalent: ""
        )
        obsHideItem.target = self
        obsHideItem.state = settings.obsHideDesktop ? .on : .off
        obsHideItem.isEnabled = (settings.obsCaptureMode > 0)
        obsMenu.addItem(obsHideItem)
        let obsParent = NSMenuItem(title: tr("直播捕获 (OBS)", "OBS Capture"), action: nil, keyEquivalent: "")
        obsParent.submenu = obsMenu
        windowMenu.addItem(obsParent)

        let windowParent = NSMenuItem(title: tr("窗口与显示", "Window & Display"), action: nil, keyEquivalent: "")
        windowParent.submenu = windowMenu
        menu.addItem(windowParent)

        // 4. 偏好与维护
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
        let langParent = NSMenuItem(title: "语言 / Language", action: nil, keyEquivalent: "")
        langParent.submenu = langMenu
        prefMenu.addItem(langParent)

        prefMenu.addItem(.separator())

        let resetPosItem = NSMenuItem(
            title: tr("重置位置", "Reset Position"),
            action: #selector(resetPosition),
            keyEquivalent: ""
        )
        resetPosItem.target = self
        prefMenu.addItem(resetPosItem)

        let resetTCCItem = NSMenuItem(
            title: tr("重置权限缓存", "Reset Permission Cache"),
            action: #selector(resetStaleTCCAndReauthorize),
            keyEquivalent: ""
        )
        resetTCCItem.target = self
        prefMenu.addItem(resetTCCItem)

        let relaunchItem = NSMenuItem(
            title: tr("重启 kkPaw", "Restart kkPaw"),
            action: #selector(relaunchApp),
            keyEquivalent: ""
        )
        relaunchItem.target = self
        prefMenu.addItem(relaunchItem)

        let prefParent = NSMenuItem(title: tr("偏好与维护", "Preferences"), action: nil, keyEquivalent: "")
        prefParent.submenu = prefMenu
        menu.addItem(prefParent)

        menu.addItem(.separator())

        // 5. Version + Quit
        let versionItem = NSMenuItem(title: "kkPaw v\(currentAppVersion)", action: nil, keyEquivalent: "")
        versionItem.isEnabled = false
        menu.addItem(versionItem)

        let quitItem = NSMenuItem(
            title: tr("退出 kkPaw", "Quit kkPaw"),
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
        permissionGuideWindow?.refreshCopy()
        overlayWindow.catView.needsDisplay = true
        wakeRenderLoopIfNeeded(forceActive: true)
    }

    @objc private func selectScale(_ sender: NSMenuItem) {
        guard let num = sender.representedObject as? NSNumber else { return }
        overlayWindow.applyScale(CGFloat(num.doubleValue))
        wakeRenderLoopIfNeeded(forceActive: true)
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
                self.overlayWindow.catView.duoEngine.routeKeyDown(k, at: now)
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
