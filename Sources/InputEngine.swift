import Foundation
import AppKit
import QuartzCore
import IOKit
import IOKit.hid
import ApplicationServices

enum InputEngineStatus: String {
    case fullHardware = "硬件级全状态监听中 (HID + EventTap)"
    case hidOnly = "硬件 HID 监听中 (游戏/打字全支持)"
    case eventTapOnly = "全局事件监听中 (EventTap)"
    case needsPermission = "需开启「输入监控」以全局监听键盘"
    case needsRestart = "已授权，键盘监听启动失败"

    var needsAttention: Bool {
        self == .needsPermission || self == .needsRestart
    }

    var permissionPillText: String {
        self == .needsRestart ? L10n.permissionPillNeedsRestart : L10n.permissionPillNeedsPermission
    }
}

/// Dual-layer full-state keyboard & mouse capture engine for macOS.
/// Layer 1: IOHIDManager (kernel HID — true NKRO, works in games, IME, modifiers, long holds).
/// Layer 2: CGEventTap (.listenOnly — catches trackpad taps, virtual/remapped keys, scroll).
/// Layer 3: Global + Local NSEvent monitors (zero-permission mouse wake + fallback input).
final class InputEngine {
    static let shared = InputEngine()

    private static let statsDayKey = "kkPaw.StatsDay"
    private static let todayKeysKey = "kkPaw.TodayKeys"
    private static let legacyKKcatStatsDayKey = "KKcat.StatsDay"
    private static let legacyKKcatTodayKeysKey = "KKcat.TodayKeys"
    private static let legacyKuroStatsDayKey = "KuroCat.StatsDay"
    private static let legacyKuroTodayKeysKey = "KuroCat.TodayKeys"

    // Unified active state
    private var hidPressedKeys = Set<PhysicalKey>()
    private var tapPressedKeys = Set<PhysicalKey>()
    private(set) var activeKeys = Set<PhysicalKey>()
    private(set) var pressedOrder: [PhysicalKey] = []

    // Mouse state (initialize lastMouseMoveTime to launch time so idle sleep works after Launch-at-Login)
    private(set) var leftMouseDown = false
    private(set) var rightMouseDown = false
    private(set) var middleMouseDown = false
    private(set) var otherMouseDown = false
    private(set) var lastMouseMoveTime: CFTimeInterval = CACurrentMediaTime()
    private(set) var lastMouseClickTime: CFTimeInterval = 0
    private(set) var lastKeyActivityTime: CFTimeInterval = 0
    private(set) var lastMouseLocation: CGPoint = NSEvent.mouseLocation
    private(set) var mouseVelocity: CGVector = .zero

    // Stats (zero-allocation midnight rollover cache)
    private(set) var totalKeystrokesToday: Int = 0
    private var recentKeyTimes: [CFTimeInterval] = []
    private var statsDayString: String = ""
    private var nextDayRolloverCFAbsoluteTime: CFAbsoluteTime = 0

    // Engine handles
    private var hidManager: IOHIDManager?
    private var eventTap: CFMachPort?
    private var eventTapRunLoopSource: CFRunLoopSource?
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var permissionCheckTimer: Timer?
    private var currentPermissionPollInterval: TimeInterval = 0
    private var isEnvironmentSleeping = false
    private var workspaceObservers: [NSObjectProtocol] = []
    private var lastReconcileTime: CFTimeInterval = 0
    private var keyDownTimes: [PhysicalKey: CFTimeInterval] = [:]
    private var mouseDownTimes: [Int: CFTimeInterval] = [:]

    // Throttled wake & global mouse tracking state
    private var lastGlobalMouseSampleTime: CFTimeInterval = 0
    private var prevGlobalMouseLocation: CGPoint = NSEvent.mouseLocation
    private var lastPollMouseTime: CFTimeInterval = 0
    private var lastActivityWakeTime: CFTimeInterval = 0
    private var activityWakeScheduled = false

    private static let keyToCGCodes: [PhysicalKey: [CGKeyCode]] = {
        var map: [PhysicalKey: [CGKeyCode]] = [:]
        for code: UInt16 in 0..<128 {
            if let key = PhysicalKey.fromCGKeyCode(code) {
                map[key, default: []].append(CGKeyCode(code))
            }
        }
        return map
    }()

    private(set) var isHIDActive = false
    private(set) var isTapActive = false

    // Callbacks
    var onKeyDown: ((PhysicalKey) -> Void)?
    var onKeyUp: ((PhysicalKey) -> Void)?
    var onMouseClick: ((Int, Bool) -> Void)?   // button (0=L,1=R,2=Other), isDown
    var onStatusChanged: ((InputEngineStatus) -> Void)?
    var onActivityWake: (() -> Void)?

    // Cached permission flags refreshed at startup and in the watchdog timer.
    private var inputMonitoringAllowed = false
    private var keyboardMonitoringAllowed = false
    private var liveKeyboardTapVerified = false
    private var fastPollDeadline: CFTimeInterval = CACurrentMediaTime() + 90.0
    private(set) var permissionRequestCount: Int = 0
    var isPermissionGuideVisible: Bool = false

    var status: InputEngineStatus {
        let hasVerifiedHID = isHIDActive && inputMonitoringAllowed
        let hasVerifiedTap = isTapActive && keyboardMonitoringAllowed
        guard keyboardMonitoringAllowed else { return .needsPermission }
        if hasVerifiedHID && hasVerifiedTap { return .fullHardware }
        if hasVerifiedHID { return .hidOnly }
        if hasVerifiedTap { return .eventTapOnly }
        return .needsRestart
    }

    private func refreshPermissions() {
        let preflightInput = CGPreflightListenEventAccess()
            || IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted
        let axTrusted = AXIsProcessTrusted()
        inputMonitoringAllowed = preflightInput
        if preflightInput || axTrusted {
            liveKeyboardTapVerified = false
        }
        keyboardMonitoringAllowed = preflightInput || axTrusted || (liveKeyboardTapVerified && isTapActive)
    }

    var currentKPM: Int {
        let now = CACurrentMediaTime()
        let cutoff = now - 10.0
        var count = 0
        for t in recentKeyTimes.reversed() {
            if t < cutoff { break }
            count += 1
        }
        return count * 6
    }

    private init() {
        loadStats()
    }

    func start() {
        startGlobalMouseMonitor()
        startLocalFallbackMonitor()
        refreshPermissions()
        tryStartHID()
        tryStartEventTap()
        notifyStatus()

        let wsCenter = NSWorkspace.shared.notificationCenter
        let sleepNames: [NSNotification.Name] = [
            NSWorkspace.willSleepNotification,
            NSWorkspace.screensDidSleepNotification,
            NSWorkspace.sessionDidResignActiveNotification
        ]
        for name in sleepNames {
            let obs = wsCenter.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                guard let self else { return }
                self.isEnvironmentSleeping = true
                self.resetAllKeys()
                self.flushStats()
                self.schedulePermissionCheckTimer(fast: false)
            }
            workspaceObservers.append(obs)
        }

        let wakeNames: [NSNotification.Name] = [
            NSWorkspace.didWakeNotification,
            NSWorkspace.screensDidWakeNotification,
            NSWorkspace.sessionDidBecomeActiveNotification,
            NSWorkspace.didActivateApplicationNotification,
            NSWorkspace.activeSpaceDidChangeNotification
        ]
        for name in wakeNames {
            let obs = wsCenter.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                guard let self else { return }
                if name == NSWorkspace.didActivateApplicationNotification {
                    self.reconcileStuckKeys(now: CACurrentMediaTime(), force: true)
                    // Only re-check when returning from or focusing System Settings while permission is pending
                    guard self.status.needsAttention else { return }
                    let frontID = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
                    if frontID == "com.apple.systempreferences" || frontID == "com.apple.Settings" {
                        self.fastPollDeadline = CACurrentMediaTime() + 90.0
                    }
                    self.checkPermissionsTick()
                    return
                }
                if name == NSWorkspace.activeSpaceDidChangeNotification {
                    self.reconcileStuckKeys(now: CACurrentMediaTime(), force: true)
                    return
                }
                self.isEnvironmentSleeping = false
                self.rolloverDayIfNeeded()
                self.checkPermissionsTick()
            }
            workspaceObservers.append(obs)
        }

        schedulePermissionCheckTimer(fast: status.needsAttention && CACurrentMediaTime() < fastPollDeadline)
    }

    func stop() {
        permissionCheckTimer?.invalidate()
        permissionCheckTimer = nil
        currentPermissionPollInterval = 0
        let wsCenter = NSWorkspace.shared.notificationCenter
        for obs in workspaceObservers {
            wsCenter.removeObserver(obs)
        }
        workspaceObservers.removeAll()
        stopHID()
        stopEventTap()
        if let gm = globalMonitor {
            NSEvent.removeMonitor(gm)
            globalMonitor = nil
        }
        if let m = localMonitor {
            NSEvent.removeMonitor(m)
            localMonitor = nil
        }
    }

    private func schedulePermissionCheckTimer(fast: Bool) {
        if isEnvironmentSleeping {
            permissionCheckTimer?.invalidate()
            permissionCheckTimer = nil
            currentPermissionPollInterval = 0
            return
        }
        let interval: TimeInterval = fast ? 1.5 : 15.0
        let tolerance: TimeInterval = fast ? 0.25 : 4.0
        if permissionCheckTimer != nil && currentPermissionPollInterval == interval {
            return
        }
        permissionCheckTimer?.invalidate()
        currentPermissionPollInterval = interval
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            self?.checkPermissionsTick()
        }
        timer.tolerance = tolerance
        RunLoop.main.add(timer, forMode: .common)
        permissionCheckTimer = timer
    }

    private func checkPermissionsTick() {
        let prevStatus = status
        let wasInputAllowed = inputMonitoringAllowed
        let wasKeyboardAllowed = keyboardMonitoringAllowed
        refreshPermissions()

        // Never allow HID to remain active without genuine Input Monitoring authorization.
        if !inputMonitoringAllowed && isHIDActive {
            stopHID()
        }
        // Tear down EventTap if TCC transitioned from allowed -> revoked.
        if (wasInputAllowed && !inputMonitoringAllowed) || (wasKeyboardAllowed && !keyboardMonitoringAllowed) {
            liveKeyboardTapVerified = false
            if isTapActive {
                stopEventTap()
            }
        }
        if let tap = eventTap, !CFMachPortIsValid(tap) {
            liveKeyboardTapVerified = false
            stopEventTap()
            refreshPermissions()
        }
        if !isHIDActive && inputMonitoringAllowed {
            tryStartHID()
        }
        if !isTapActive && keyboardMonitoringAllowed {
            tryStartEventTap()
        } else if isTapActive, let tap = eventTap, !CGEvent.tapIsEnabled(tap: tap) {
            CGEvent.tapEnable(tap: tap, enable: true)
            if !CGEvent.tapIsEnabled(tap: tap) {
                liveKeyboardTapVerified = false
                stopEventTap()
                refreshPermissions()
            }
        }
        let now = CACurrentMediaTime()
        let frontID = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
        let inSystemSettings = (frontID == "com.apple.systempreferences" || frontID == "com.apple.Settings")
        if (inSystemSettings || isPermissionGuideVisible) && !isTapActive && !keyboardMonitoringAllowed {
            // Live-probe ONLY a keyboard-only (.keyDown/.keyUp) listen-only EventTap (does not prompt TCC)
            // to detect if macOS just granted keyboard access in this PID even when SkyLight caches preflight=false.
            if probeKeyboardOnlyEventTap() {
                liveKeyboardTapVerified = true
                keyboardMonitoringAllowed = true
                tryStartEventTap()
                if !isTapActive {
                    liveKeyboardTapVerified = false
                    refreshPermissions()
                }
            }
        }
        let current = status
        let wantFast = (current.needsAttention || isPermissionGuideVisible)
            && (now < fastPollDeadline || inSystemSettings || isPermissionGuideVisible)
        schedulePermissionCheckTimer(fast: wantFast)
        if current != prevStatus {
            notifyStatus()
        }
    }

    private func notifyActivityWake(now: CFTimeInterval, isDirectInput: Bool) {
        let minInterval: CFTimeInterval = isDirectInput ? 0.012 : 0.03
        guard now - lastActivityWakeTime >= minInterval else { return }
        lastActivityWakeTime = now
        if Thread.isMainThread {
            onActivityWake?()
        } else if !activityWakeScheduled {
            activityWakeScheduled = true
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.activityWakeScheduled = false
                self.onActivityWake?()
            }
        }
    }

    func boostPermissionPolling() {
        fastPollDeadline = CACurrentMediaTime() + 120.0
        schedulePermissionCheckTimer(fast: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            self?.checkPermissionsTick()
        }
    }

    /// Request macOS Input Monitoring permission and open System Settings directly.
    func requestPermissionsAndOpenSettings() {
        permissionRequestCount += 1
        fastPollDeadline = CACurrentMediaTime() + 120.0
        schedulePermissionCheckTimer(fast: true)
        CGRequestListenEventAccess()
        IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Purge stale TCC code-signing requirement (e.g. after switching Apple Development -> Developer ID cert)
    /// so macOS binds Input Monitoring cleanly to the current app bundle signature.
    @discardableResult
    func resetStaleTCCPermission() -> Bool {
        guard let bundleID = Bundle.main.bundleIdentifier else { return false }
        liveKeyboardTapVerified = false
        var ok = true
        for service in ["ListenEvent", "Accessibility"] {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
            proc.arguments = ["reset", service, bundleID]
            do {
                try proc.run()
                proc.waitUntilExit()
                if proc.terminationStatus != 0 { ok = false }
            } catch {
                ok = false
            }
        }
        return ok
    }

    /// Called from the active render loop to sample global cursor motion (requires zero permissions).
    func pollMouse(dt: CGFloat) {
        let now = CACurrentMediaTime()
        lastPollMouseTime = now
        let loc = NSEvent.mouseLocation
        let dx = loc.x - lastMouseLocation.x
        let dy = loc.y - lastMouseLocation.y
        let dist = hypot(dx, dy)
        if dist > 0.4 {
            lastMouseMoveTime = now
            if dt > 0.001 {
                mouseVelocity = CGVector(dx: dx / dt, dy: dy / dt)
            }
        } else {
            mouseVelocity = CGVector(dx: mouseVelocity.dx * 0.82, dy: mouseVelocity.dy * 0.82)
        }
        lastMouseLocation = loc

        // Keep KPM sliding window clean
        if let oldest = recentKeyTimes.first, now - oldest > 12.0 {
            recentKeyTimes.removeAll { now - $0 > 12.0 }
        }
        reconcileStuckKeys(now: now)
    }

    private func isKeyPhysicallyDown(_ key: PhysicalKey) -> Bool {
        if key == .fn {
            return CGEventSource.flagsState(.hidSystemState).contains(.maskSecondaryFn)
                && CGEventSource.flagsState(.combinedSessionState).contains(.maskSecondaryFn)
        }
        if key == .capsLock {
            return CGEventSource.keyState(.hidSystemState, key: 57)
                && CGEventSource.keyState(.combinedSessionState, key: 57)
        }
        guard let codes = Self.keyToCGCodes[key] else { return false }
        return codes.contains {
            CGEventSource.keyState(.hidSystemState, key: $0)
                && CGEventSource.keyState(.combinedSessionState, key: $0)
        }
    }

    private func reconcileStuckKeys(now: CFTimeInterval, force: Bool = false) {
        guard force || now - lastReconcileTime >= 0.20 else { return }
        lastReconcileTime = now

        // Always keep pressedOrder strictly synced with activeKeys (guards against stopHID/stopEventTap races).
        if pressedOrder.count != activeKeys.count {
            pressedOrder.removeAll { !activeKeys.contains($0) }
        }

        if !activeKeys.isEmpty {
            var stale: [PhysicalKey] = []
            for key in activeKeys {
                let heldFor = now - (keyDownTimes[key] ?? 0)
                if key == .capsLock {
                    if heldFor > 0.45 || (force && !isKeyPhysicallyDown(key)) {
                        stale.append(key)
                    }
                } else if (force || heldFor > 0.25) && !isKeyPhysicallyDown(key) {
                    stale.append(key)
                }
            }
            if !stale.isEmpty {
                for key in stale {
                    hidPressedKeys.remove(key)
                    tapPressedKeys.remove(key)
                    keyDownTimes.removeValue(forKey: key)
                }
                recomputeUnifiedKeys()
                for key in stale {
                    onKeyUp?(key)
                }
            }
        }

        if leftMouseDown || rightMouseDown || middleMouseDown || otherMouseDown {
            let buttons = NSEvent.pressedMouseButtons
            if leftMouseDown && (force || (now - (mouseDownTimes[0] ?? 0)) > 0.35) && (buttons & 1) == 0 {
                updateMouseButton(0, isDown: false)
            }
            if rightMouseDown && (force || (now - (mouseDownTimes[1] ?? 0)) > 0.35) && (buttons & 2) == 0 {
                updateMouseButton(1, isDown: false)
            }
            if (middleMouseDown || otherMouseDown) && (force || (now - (mouseDownTimes[2] ?? 0)) > 0.35) && (buttons & ~3) == 0 {
                updateMouseButton(2, isDown: false)
            }
        }
    }

    func resetAllKeys() {
        let prev = activeKeys
        hidPressedKeys.removeAll()
        tapPressedKeys.removeAll()
        keyDownTimes.removeAll()
        pressedOrder.removeAll()
        recomputeUnifiedKeys()
        for key in prev {
            onKeyUp?(key)
        }
        if leftMouseDown { updateMouseButton(0, isDown: false) }
        if rightMouseDown { updateMouseButton(1, isDown: false) }
        if middleMouseDown || otherMouseDown { updateMouseButton(2, isDown: false) }
        mouseDownTimes.removeAll()
    }

    // MARK: - Layer 1: IOHIDManager (Raw Kernel HID — Best for Games + IME)

    private func tryStartHID() {
        guard !isHIDActive else { return }
        guard inputMonitoringAllowed else { return }

        let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))

        let matches: [[String: Any]] = [
            [
                kIOHIDDeviceUsagePageKey as String: kHIDPage_GenericDesktop,
                kIOHIDDeviceUsageKey as String: kHIDUsage_GD_Keyboard
            ],
            [
                kIOHIDDeviceUsagePageKey as String: kHIDPage_GenericDesktop,
                kIOHIDDeviceUsageKey as String: kHIDUsage_GD_Keypad
            ],
            [
                kIOHIDDeviceUsagePageKey as String: kHIDPage_GenericDesktop,
                kIOHIDDeviceUsageKey as String: kHIDUsage_GD_Mouse
            ]
        ]

        IOHIDManagerSetDeviceMatchingMultiple(manager, matches as CFArray)

        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterInputValueCallback(manager, { ctx, _, _, value in
            guard let ctx else { return }
            let engine = Unmanaged<InputEngine>.fromOpaque(ctx).takeUnretainedValue()
            engine.handleHIDValue(value)
        }, context)

        IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        let openResult = IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        if openResult == kIOReturnSuccess {
            self.hidManager = manager
            self.isHIDActive = true
        } else {
            IOHIDManagerUnscheduleFromRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
            self.isHIDActive = false
        }
    }

    private func stopHID() {
        if let manager = hidManager {
            IOHIDManagerUnscheduleFromRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
            IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
            hidManager = nil
        }
        isHIDActive = false
        hidPressedKeys.removeAll()
        recomputeUnifiedKeys()
    }

    private func handleHIDValue(_ value: IOHIDValue) {
        let element = IOHIDValueGetElement(value)
        let usagePage = IOHIDElementGetUsagePage(element)
        let usage = IOHIDElementGetUsage(element)
        let intVal = IOHIDValueGetIntegerValue(value)

        // Standard Keyboard / Keypad page (0x07)
        if usagePage == UInt32(kHIDPage_KeyboardOrKeypad) {
            guard usage >= 0x04 else { return }
            if let key = PhysicalKey.fromHIDUsage(usage) {
                setKeyState(key, isDown: intVal != 0, fromHID: true)
            }
            return
        }

        // Apple Built-in / Magic Keyboard Fn key (Apple Vendor Top Case page 0xFF, usage 0x03)
        if usagePage == 0xFF && usage == 0x03 {
            setKeyState(.fn, isDown: intVal != 0, fromHID: true)
            return
        }

        // Mouse buttons (Page 0x09)
        if usagePage == UInt32(kHIDPage_Button) {
            let isDown = intVal != 0
            if usage == 1 {
                updateMouseButton(0, isDown: isDown)
            } else if usage == 2 {
                updateMouseButton(1, isDown: isDown)
            } else if usage >= 3 && usage <= 8 {
                updateMouseButton(2, isDown: isDown)
            }
        }
    }

    // MARK: - Layer 2: CGEventTap (Listen-Only Companion for Trackpad, Virtual Keys & Scroll)

    /// Probes ONLY keyboard events (.keyDown / .keyUp) with a listen-only EventTap.
    /// Unlike mouse masks or IOHIDManagerOpen, a keyboard-only tap only succeeds and stays enabled
    /// when macOS has genuinely granted keyboard monitoring access to this process.
    private func probeKeyboardOnlyEventTap() -> Bool {
        let keyboardMask: CGEventMask = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
        guard let probeTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: keyboardMask,
            callback: { _, _, event, _ in
                Unmanaged.passUnretained(event)
            },
            userInfo: nil
        ) else {
            return false
        }
        CGEvent.tapEnable(tap: probeTap, enable: true)
        let enabled = CFMachPortIsValid(probeTap) && CGEvent.tapIsEnabled(tap: probeTap)
        CGEvent.tapEnable(tap: probeTap, enable: false)
        CFMachPortInvalidate(probeTap)
        return enabled
    }

    private func tryStartEventTap() {
        guard !isTapActive else { return }
        guard keyboardMonitoringAllowed else { return }

        var mask: CGEventMask = 0
        let types: [CGEventType] = [
            .keyDown, .keyUp, .flagsChanged,
            .leftMouseDown, .leftMouseUp, .leftMouseDragged,
            .rightMouseDown, .rightMouseUp,
            .otherMouseDown, .otherMouseUp,
            .scrollWheel
        ]
        for t in types {
            mask |= (1 << t.rawValue)
        }

        let context = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: mask,
            callback: { _, type, event, ctx in
                guard let ctx else { return Unmanaged.passUnretained(event) }
                let engine = Unmanaged<InputEngine>.fromOpaque(ctx).takeUnretainedValue()
                engine.handleCGEvent(type: type, event: event)
                return Unmanaged.passUnretained(event)
            },
            userInfo: context
        ) else {
            isTapActive = false
            return
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)

        guard CFMachPortIsValid(tap), CGEvent.tapIsEnabled(tap: tap) else {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            CFMachPortInvalidate(tap)
            isTapActive = false
            return
        }

        self.eventTap = tap
        self.eventTapRunLoopSource = source
        self.isTapActive = true
    }

    private func stopEventTap() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source = eventTapRunLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        if let tap = eventTap {
            CFMachPortInvalidate(tap)
        }
        eventTap = nil
        eventTapRunLoopSource = nil
        isTapActive = false
        tapPressedKeys.removeAll()
        recomputeUnifiedKeys()
    }

    private func handleCGEvent(type: CGEventType, event: CGEvent) {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            reconcileStuckKeys(now: CACurrentMediaTime(), force: true)
            return
        }

        switch type {
        case .keyDown:
            let isRepeat = event.getIntegerValueField(.keyboardEventAutorepeat) != 0
            let keyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
            if let key = PhysicalKey.fromCGKeyCode(keyCode), !isRepeat {
                if isHIDActive && !hidPressedKeys.contains(key) && !isKeyPhysicallyDown(key) {
                    setKeyState(key, isDown: true, fromHID: false)
                    setKeyState(key, isDown: false, fromHID: false)
                } else {
                    setKeyState(key, isDown: true, fromHID: false)
                }
            }
        case .keyUp:
            let keyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
            if let key = PhysicalKey.fromCGKeyCode(keyCode) {
                setKeyState(key, isDown: false, fromHID: false)
            }
        case .flagsChanged:
            let keyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
            let flags = event.flags
            if let key = PhysicalKey.fromCGKeyCode(keyCode) {
                if key == .capsLock {
                    if !isHIDActive {
                        setKeyState(.capsLock, isDown: true, fromHID: false)
                        setKeyState(.capsLock, isDown: false, fromHID: false)
                    }
                } else {
                    let isDown = isModifierKeyDown(key: key, flags: flags)
                    setKeyState(key, isDown: isDown, fromHID: false)
                }
            }
            if !flags.contains(.maskShift) {
                if tapPressedKeys.contains(.leftShift) { setKeyState(.leftShift, isDown: false, fromHID: false) }
                if tapPressedKeys.contains(.rightShift) { setKeyState(.rightShift, isDown: false, fromHID: false) }
            }
            if !flags.contains(.maskControl) {
                if tapPressedKeys.contains(.leftControl) { setKeyState(.leftControl, isDown: false, fromHID: false) }
                if tapPressedKeys.contains(.rightControl) { setKeyState(.rightControl, isDown: false, fromHID: false) }
            }
            if !flags.contains(.maskAlternate) {
                if tapPressedKeys.contains(.leftOption) { setKeyState(.leftOption, isDown: false, fromHID: false) }
                if tapPressedKeys.contains(.rightOption) { setKeyState(.rightOption, isDown: false, fromHID: false) }
            }
            if !flags.contains(.maskCommand) {
                if tapPressedKeys.contains(.leftCommand) { setKeyState(.leftCommand, isDown: false, fromHID: false) }
                if tapPressedKeys.contains(.rightCommand) { setKeyState(.rightCommand, isDown: false, fromHID: false) }
            }
        case .leftMouseDown:
            updateMouseButton(0, isDown: true)
        case .leftMouseUp:
            updateMouseButton(0, isDown: false)
        case .leftMouseDragged:
            let now = CACurrentMediaTime()
            lastMouseMoveTime = now
            notifyActivityWake(now: now, isDirectInput: false)
        case .rightMouseDown:
            updateMouseButton(1, isDown: true)
        case .rightMouseUp:
            updateMouseButton(1, isDown: false)
        case .otherMouseDown:
            updateMouseButton(2, isDown: true)
        case .otherMouseUp:
            updateMouseButton(2, isDown: false)
        case .scrollWheel:
            let now = CACurrentMediaTime()
            lastMouseMoveTime = now
            notifyActivityWake(now: now, isDirectInput: false)
        default:
            break
        }
    }

    private func isModifierKeyDown(key: PhysicalKey, flags: CGEventFlags) -> Bool {
        let raw = flags.rawValue
        switch key {
        case .leftShift:
            if !flags.contains(.maskShift) { return false }
            return (raw & 0x0006) != 0 ? (raw & 0x0002) != 0 : true
        case .rightShift:
            if !flags.contains(.maskShift) { return false }
            return (raw & 0x0006) != 0 ? (raw & 0x0004) != 0 : true
        case .leftControl:
            if !flags.contains(.maskControl) { return false }
            return (raw & 0x2001) != 0 ? (raw & 0x0001) != 0 : true
        case .rightControl:
            if !flags.contains(.maskControl) { return false }
            return (raw & 0x2001) != 0 ? (raw & 0x2000) != 0 : true
        case .leftOption:
            if !flags.contains(.maskAlternate) { return false }
            return (raw & 0x0060) != 0 ? (raw & 0x0020) != 0 : true
        case .rightOption:
            if !flags.contains(.maskAlternate) { return false }
            return (raw & 0x0060) != 0 ? (raw & 0x0040) != 0 : true
        case .leftCommand:
            if !flags.contains(.maskCommand) { return false }
            return (raw & 0x0018) != 0 ? (raw & 0x0008) != 0 : true
        case .rightCommand:
            if !flags.contains(.maskCommand) { return false }
            return (raw & 0x0018) != 0 ? (raw & 0x0010) != 0 : true
        case .capsLock: return flags.contains(.maskAlphaShift)
        case .fn: return flags.contains(.maskSecondaryFn)
        default: return false
        }
    }

    // MARK: - Layer 3: Global Mouse Wake (Zero Permissions) & Local Fallback Monitor

    private func startGlobalMouseMonitor() {
        if let gm = globalMonitor {
            NSEvent.removeMonitor(gm)
            globalMonitor = nil
        }
        prevGlobalMouseLocation = NSEvent.mouseLocation
        globalMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged, .scrollWheel]
        ) { [weak self] event in
            guard let self else { return }
            let now = CACurrentMediaTime()
            guard now - self.lastGlobalMouseSampleTime >= 0.016 else { return }
            let sampleDt = CGFloat(now - self.lastGlobalMouseSampleTime)
            self.lastGlobalMouseSampleTime = now
            let loc = NSEvent.mouseLocation
            let gdx = loc.x - self.prevGlobalMouseLocation.x
            let gdy = loc.y - self.prevGlobalMouseLocation.y
            self.prevGlobalMouseLocation = loc
            if hypot(gdx, gdy) > 0.4 || event.type == .scrollWheel {
                self.lastMouseMoveTime = now
                // Update coarse location/velocity when active render-loop polling is idle or paused
                if now - self.lastPollMouseTime > 0.09 {
                    self.lastMouseLocation = loc
                    if sampleDt > 0.01 && sampleDt < 0.5 {
                        self.mouseVelocity = CGVector(dx: gdx / sampleDt, dy: gdy / sampleDt)
                    }
                }
                self.notifyActivityWake(now: now, isDirectInput: false)
            }
        }
    }

    private func startLocalFallbackMonitor() {
        if let m = localMonitor {
            NSEvent.removeMonitor(m)
            localMonitor = nil
        }
        let mask: NSEvent.EventTypeMask = [
            .keyDown, .keyUp, .flagsChanged,
            .mouseMoved, .leftMouseDown, .rightMouseDown, .leftMouseDragged, .scrollWheel
        ]
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
            guard let self else { return event }
            switch event.type {
            case .keyDown, .keyUp, .flagsChanged:
                if !self.isHIDActive && !self.isTapActive {
                    if event.type == .keyDown && !event.isARepeat {
                        if let key = PhysicalKey.fromCGKeyCode(event.keyCode) {
                            self.setKeyState(key, isDown: true, fromHID: false)
                        }
                    } else if event.type == .keyUp {
                        if let key = PhysicalKey.fromCGKeyCode(event.keyCode) {
                            self.setKeyState(key, isDown: false, fromHID: false)
                        }
                    } else if event.type == .flagsChanged {
                        if let key = PhysicalKey.fromCGKeyCode(event.keyCode) {
                            let cgFlags = CGEventFlags(rawValue: UInt64(event.modifierFlags.rawValue))
                            self.setKeyState(key, isDown: self.isModifierKeyDown(key: key, flags: cgFlags), fromHID: false)
                        }
                    }
                }
            case .leftMouseDown, .rightMouseDown:
                let now = CACurrentMediaTime()
                self.lastMouseMoveTime = now
                self.lastMouseClickTime = now
                self.notifyActivityWake(now: now, isDirectInput: true)
            case .mouseMoved, .leftMouseDragged, .scrollWheel:
                let now = CACurrentMediaTime()
                if now - self.lastGlobalMouseSampleTime >= 0.08 {
                    self.lastGlobalMouseSampleTime = now
                    self.lastMouseMoveTime = now
                    self.notifyActivityWake(now: now, isDirectInput: false)
                }
            default:
                break
            }
            return event
        }
    }

    // MARK: - Unified Deduplicated State

    private func setKeyState(_ key: PhysicalKey, isDown: Bool, fromHID: Bool) {
        let wasActive = activeKeys.contains(key)

        if fromHID {
            if isDown {
                hidPressedKeys.insert(key)
            } else {
                hidPressedKeys.remove(key)
                tapPressedKeys.remove(key)
            }
        } else {
            if isDown {
                tapPressedKeys.insert(key)
            } else {
                tapPressedKeys.remove(key)
                if !isHIDActive || !isKeyPhysicallyDown(key) {
                    hidPressedKeys.remove(key)
                }
            }
        }

        recomputeUnifiedKeys()
        let isNowActive = activeKeys.contains(key)

        if !wasActive && isNowActive {
            let now = CACurrentMediaTime()
            lastKeyActivityTime = now
            keyDownTimes[key] = now
            recentKeyTimes.append(now)
            if let oldest = recentKeyTimes.first, now - oldest > 12.0 {
                recentKeyTimes.removeAll { now - $0 > 12.0 }
            }
            incrementTodayStats()
            pressedOrder.removeAll { $0 == key }
            pressedOrder.append(key)
            onKeyDown?(key)
            notifyActivityWake(now: now, isDirectInput: true)
        } else if wasActive && !isNowActive {
            keyDownTimes.removeValue(forKey: key)
            pressedOrder.removeAll { $0 == key }
            onKeyUp?(key)
        }
    }

    private func recomputeUnifiedKeys() {
        activeKeys = hidPressedKeys.union(tapPressedKeys)
        pressedOrder.removeAll { !activeKeys.contains($0) }
        for k in keyDownTimes.keys where !activeKeys.contains(k) {
            keyDownTimes.removeValue(forKey: k)
        }
    }

    private func updateMouseButton(_ button: Int, isDown: Bool) {
        let prev: Bool
        switch button {
        case 0:
            prev = leftMouseDown
            leftMouseDown = isDown
        case 1:
            prev = rightMouseDown
            rightMouseDown = isDown
        case 2:
            prev = middleMouseDown || otherMouseDown
            middleMouseDown = isDown
            otherMouseDown = isDown
        default:
            prev = otherMouseDown
            otherMouseDown = isDown
        }
        if prev != isDown {
            let now = CACurrentMediaTime()
            lastMouseMoveTime = now
            if isDown {
                lastMouseClickTime = now
                mouseDownTimes[button] = now
            } else {
                mouseDownTimes.removeValue(forKey: button)
            }
            onMouseClick?(button, isDown)
            notifyActivityWake(now: now, isDirectInput: true)
        } else if !isDown {
            mouseDownTimes.removeValue(forKey: button)
        }
    }

    private func notifyStatus() {
        if Thread.isMainThread {
            onStatusChanged?(status)
        } else {
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.onStatusChanged?(self.status)
            }
        }
    }

    // MARK: - Zero-Allocation Daily Stats Persistence

    private static func computeDayInfo(for date: Date) -> (dayString: String, nextRollover: CFAbsoluteTime) {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        let y = comps.year ?? 2026
        let m = comps.month ?? 1
        let d = comps.day ?? 1
        let dayString = String(format: "%04d-%02d-%02d", y, m, d)
        let startOfDay = cal.startOfDay(for: date)
        let nextMidnight = cal.date(byAdding: .day, value: 1, to: startOfDay)
            ?? startOfDay.addingTimeInterval(86400)
        return (dayString, nextMidnight.timeIntervalSinceReferenceDate)
    }

    func rolloverDayIfNeeded(nowAbs: CFAbsoluteTime = CFAbsoluteTimeGetCurrent()) {
        guard nowAbs >= nextDayRolloverCFAbsoluteTime else { return }
        let info = Self.computeDayInfo(for: Date(timeIntervalSinceReferenceDate: nowAbs))
        nextDayRolloverCFAbsoluteTime = info.nextRollover
        if info.dayString != statsDayString {
            statsDayString = info.dayString
            totalKeystrokesToday = 0
            let d = UserDefaults.standard
            d.set(info.dayString, forKey: Self.statsDayKey)
            d.set(0, forKey: Self.todayKeysKey)
        }
    }

    private func loadStats() {
        let d = UserDefaults.standard
        let info = Self.computeDayInfo(for: Date())
        statsDayString = info.dayString
        nextDayRolloverCFAbsoluteTime = info.nextRollover

        let savedDay: String
        let savedKeys: Int
        if let day = d.string(forKey: Self.statsDayKey) {
            savedDay = day
            savedKeys = d.integer(forKey: Self.todayKeysKey)
        } else if let kkDay = d.string(forKey: Self.legacyKKcatStatsDayKey) {
            savedDay = kkDay
            savedKeys = d.integer(forKey: Self.legacyKKcatTodayKeysKey)
        } else if let legacyDay = d.string(forKey: Self.legacyKuroStatsDayKey) {
            savedDay = legacyDay
            savedKeys = d.integer(forKey: Self.legacyKuroTodayKeysKey)
        } else {
            savedDay = ""
            savedKeys = 0
        }

        if savedDay == info.dayString {
            totalKeystrokesToday = savedKeys
            d.set(info.dayString, forKey: Self.statsDayKey)
            d.set(savedKeys, forKey: Self.todayKeysKey)
        } else {
            totalKeystrokesToday = 0
            d.set(info.dayString, forKey: Self.statsDayKey)
            d.set(0, forKey: Self.todayKeysKey)
        }
    }

    private func incrementTodayStats() {
        let nowAbs = CFAbsoluteTimeGetCurrent()
        if nowAbs >= nextDayRolloverCFAbsoluteTime {
            rolloverDayIfNeeded(nowAbs: nowAbs)
        }
        totalKeystrokesToday += 1
        if totalKeystrokesToday % 10 == 0 {
            UserDefaults.standard.set(totalKeystrokesToday, forKey: Self.todayKeysKey)
        }
    }

    func flushStats() {
        rolloverDayIfNeeded()
        let d = UserDefaults.standard
        d.set(statsDayString, forKey: Self.statsDayKey)
        d.set(totalKeystrokesToday, forKey: Self.todayKeysKey)
    }
}
