import Foundation
import AppKit

private struct RenderedPose {
    struct Appearance: Equatable {
        let duoMode: Bool
        let coat: CatCoatTheme
        let partnerCoat: CatCoatTheme
        let keyboard: KeyboardTheme
        let eyes: EyeColorTheme
        let partnerEyes: EyeColorTheme
        let showsLegends: Bool
        let size: CGSize
        let flipped: Bool
        let captureMode: Int
        let showEditControls: Bool
        let englishLabels: Bool
        let showPermissionPill: Bool
        let permissionPillText: String
    }

    let appearance: Appearance
    let hasEffects: Bool
    let duoInteractionActive: Bool
    let head: CGPoint
    let tail: CGPoint
    let tailBend: CGPoint
    let leftPaw: CGPoint
    let rightPaw: CGPoint
    let hindFoot: CGPoint
    let hindFootActive: CGFloat
    let eyeClosure: CGFloat
    let yawn: CGFloat
    let lie: CGFloat
    let headTurn: CGPoint
    let headTilt: CGFloat
    let eyeGaze: CGPoint
    let mouseOffset: CGPoint
    let pawOnMouse: Bool
    let partnerHead: CGPoint
    let partnerTail: CGPoint
    let partnerTailBend: CGPoint
    let partnerLeftPaw: CGPoint
    let partnerRightPaw: CGPoint
    let partnerEyeClosure: CGFloat
    let partnerYawn: CGFloat
    let partnerLie: CGFloat
    let partnerHeadTurn: CGPoint
    let partnerHeadTilt: CGFloat
    let partnerEyeGaze: CGPoint

    init(duoEngine: DuoEngine, settings: CatSettings, size: CGSize, status: InputEngineStatus) {
        let physics = duoEngine.leftPhysics
        let partner = duoEngine.rightPhysics
        let duoMode = settings.duoMode
        let coat = settings.coatTheme
        let partnerCoat = settings.partnerCoatTheme

        appearance = Appearance(
            duoMode: duoMode,
            coat: coat,
            partnerCoat: partnerCoat,
            keyboard: settings.keyboardTheme,
            eyes: settings.eyeTheme,
            partnerEyes: settings.partnerEyeTheme,
            showsLegends: settings.showKeyLegends,
            size: size,
            flipped: settings.flipHorizontal,
            captureMode: settings.obsCaptureMode,
            showEditControls: settings.isEditMode,
            englishLabels: settings.isEnglish,
            showPermissionPill: status.needsAttention,
            permissionPillText: status.permissionPillText
        )
        duoInteractionActive = duoMode && duoEngine.isInteractionActive
        let leftEffects = physics.isMarqueeAnimating || !physics.sparkles.isEmpty
            || !physics.floatingKeycaps.isEmpty || !physics.keyGlow.isEmpty
            || physics.angerIntensity.value > 0.02 || physics.dizzyIntensity.value > 0.02
            || physics.scruffDrag.value > 0.02
        let rightEffects = duoMode && (!partner.sparkles.isEmpty
            || partner.angerIntensity.value > 0.02 || partner.dizzyIntensity.value > 0.02
            || partner.scruffDrag.value > 0.02)
        hasEffects = leftEffects || rightEffects || duoInteractionActive

        head = CatRenderer.headPosition(physics, coat: coat)
        let tailCurve = CatRenderer.tailCurve(physics)
        tail = tailCurve.tip
        tailBend = tailCurve.control2
        leftPaw = physics.leftPaw.point
        rightPaw = physics.rightPaw.point
        hindFoot = physics.hindFoot.point
        hindFootActive = physics.hindFootActive.value
        eyeClosure = physics.effectiveEyeClosure
        yawn = physics.yawnAmount
        lie = physics.lieIntensity.value
        headTurn = CGPoint(x: physics.headYaw.value, y: physics.headPitch.value)
        headTilt = physics.headTilt.value
        eyeGaze = physics.eyeGaze.point
        mouseOffset = physics.mouseOffset.point
        pawOnMouse = physics.leftPawOnMouse

        if duoMode {
            partnerHead = CatRenderer.headPosition(partner, coat: partnerCoat)
            let pTail = CatRenderer.tailCurve(partner)
            partnerTail = pTail.tip
            partnerTailBend = pTail.control2
            partnerLeftPaw = partner.leftPaw.point
            partnerRightPaw = partner.rightPaw.point
            partnerEyeClosure = partner.effectiveEyeClosure
            partnerYawn = partner.yawnAmount
            partnerLie = partner.lieIntensity.value
            partnerHeadTurn = CGPoint(x: partner.headYaw.value, y: partner.headPitch.value)
            partnerHeadTilt = partner.headTilt.value
            partnerEyeGaze = partner.eyeGaze.point
        } else {
            partnerHead = .zero
            partnerTail = .zero
            partnerTailBend = .zero
            partnerLeftPaw = .zero
            partnerRightPaw = .zero
            partnerEyeClosure = 0
            partnerYawn = 0
            partnerLie = 0
            partnerHeadTurn = .zero
            partnerHeadTilt = 0
            partnerEyeGaze = .zero
        }
    }

    func visiblyDiffers(from previous: RenderedPose) -> Bool {
        if appearance != previous.appearance || hasEffects || previous.hasEffects
            || duoInteractionActive || previous.duoInteractionActive
            || pawOnMouse != previous.pawOnMouse { return true }
        func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }
        // Estimate how far visible features moved in canvas coordinates, then convert to screen points.
        let footWeight = max(hindFootActive, previous.hindFootActive)
        var movement = max(
            distance(head, previous.head),
            distance(tail, previous.tail),
            distance(tailBend, previous.tailBend),
            distance(leftPaw, previous.leftPaw),
            distance(rightPaw, previous.rightPaw),
            distance(hindFoot, previous.hindFoot) * footWeight,
            abs(hindFootActive - previous.hindFootActive) * 32,
            abs(eyeClosure - previous.eyeClosure) * 40,
            abs(yawn - previous.yawn) * 30,
            abs(lie - previous.lie) * 62,
            distance(headTurn, previous.headTurn) * 24,
            abs(headTilt - previous.headTilt) * 52,
            distance(eyeGaze, previous.eyeGaze) * 10,
            distance(mouseOffset, previous.mouseOffset)
        )
        if appearance.duoMode {
            let partnerMovement = max(
                distance(partnerHead, previous.partnerHead),
                distance(partnerTail, previous.partnerTail),
                distance(partnerTailBend, previous.partnerTailBend),
                distance(partnerLeftPaw, previous.partnerLeftPaw),
                distance(partnerRightPaw, previous.partnerRightPaw),
                abs(partnerEyeClosure - previous.partnerEyeClosure) * 40,
                abs(partnerYawn - previous.partnerYawn) * 30,
                abs(partnerLie - previous.partnerLie) * 62,
                distance(partnerHeadTurn, previous.partnerHeadTurn) * 24,
                abs(partnerHeadTilt - previous.partnerHeadTilt) * 52,
                distance(partnerEyeGaze, previous.partnerEyeGaze) * 10
            )
            movement = max(movement, partnerMovement)
        }
        let activeSize = appearance.duoMode ? CatPhysics.duoCanvasSize : CatPhysics.soloCanvasSize
        let scale = max(appearance.size.width / activeSize.width,
                        appearance.size.height / activeSize.height)
        return movement * scale >= 0.14
    }
}

final class CatCanvasView: NSView {
    let duoEngine = DuoEngine()
    var physics: CatPhysics { duoEngine.leftPhysics }
    var onRequestPermission: (() -> Void)?
    var onRightClickMenu: ((NSEvent) -> Void)?

    private var lastHoverCanvasPt: CGPoint?
    private var lastHoverWasPartner = false
    private var wasCursorInsideWindow = false
    private var isDragging = false
    private var activeResizeCorner: Int = -1 // -1 = none, 0=TL, 1=TR, 2=BL, 3=BR
    private var resizeAnchorScreenPt: CGPoint = .zero
    private var resizeStartFrame: CGRect = .zero
    private var dragStartScreenPt: CGPoint = .zero
    private var dragStartWindowOrigin: CGPoint = .zero
    private var isShowingOpenHand = false
    private var lastDrawnPose: RenderedPose?

    var isDraggingOrResizing: Bool { isDragging || activeResizeCorner >= 0 }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }
    override var acceptsFirstResponder: Bool { false }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        configureLayerBacking()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configureLayerBacking()
    }

    private func configureLayerBacking() {
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        layer?.isOpaque = false
        layer?.backgroundColor = CGColor.clear
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let backingScale = window?.backingScaleFactor {
            layer?.contentsScale = backingScale
        }
        needsDisplay = true
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        if let backingScale = window?.backingScaleFactor {
            layer?.contentsScale = backingScale
        }
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.clear(bounds)

        let canvasSize = CatPhysics.activeCanvasSize
        let scaleX = bounds.width / canvasSize.width
        let scaleY = bounds.height / canvasSize.height
        ctx.saveGState()
        ctx.scaleBy(x: scaleX, y: scaleY)

        let settings = CatSettings.shared
        let status = InputEngine.shared.status
        CatRenderer.draw(
            in: ctx,
            physics: duoEngine.leftPhysics,
            showPermissionPill: status.needsAttention,
            permissionPillText: status.permissionPillText,
            partnerPhysics: settings.duoMode ? duoEngine.rightPhysics : nil,
            duoSparks: duoEngine.duoSparks
        )
        lastDrawnPose = RenderedPose(duoEngine: duoEngine, settings: settings, size: bounds.size, status: status)
        ctx.restoreGState()
    }

    func poseNeedsDisplay() -> Bool {
        guard let previous = lastDrawnPose else { return true }
        let current = RenderedPose(
            duoEngine: duoEngine,
            settings: CatSettings.shared,
            size: bounds.size,
            status: InputEngine.shared.status
        )
        return current.visiblyDiffers(from: previous)
    }

    func canvasPoint(fromScreenPoint screenPt: CGPoint) -> CGPoint? {
        guard let win = window else { return nil }
        let frame = win.frame
        guard frame.contains(screenPt) else { return nil }
        let canvasSize = CatPhysics.activeCanvasSize
        let localX = (screenPt.x - frame.minX) / frame.width * canvasSize.width
        // Convert bottom-up screen Y to flipped top-down canvas Y
        let localY = (frame.maxY - screenPt.y) / frame.height * canvasSize.height
        return CGPoint(x: localX, y: localY)
    }

    /// Smart click-through & petting stroke check with O(1) early-exit when cursor is outside window.
    func updateHoverAndClickThrough() {
        guard let win = window else { return }
        if isDraggingOrResizing {
            win.ignoresMouseEvents = false
            return
        }

        let screenPt = NSEvent.mouseLocation
        let winFrame = win.frame
        if !winFrame.contains(screenPt) {
            if !wasCursorInsideWindow && win.ignoresMouseEvents && !isShowingOpenHand {
                return
            }
            wasCursorInsideWindow = false
            lastHoverCanvasPt = nil
            lastHoverWasPartner = false
            duoEngine.leftPhysics.updateTailHover(canvasPoint: nil)
            duoEngine.rightPhysics.updateTailHover(canvasPoint: nil)
            if !win.ignoresMouseEvents {
                win.ignoresMouseEvents = true
            }
            resetCursorIfNeeded()
            return
        }

        wasCursorInsideWindow = true
        let canvasSize = CatPhysics.activeCanvasSize
        let pt = CGPoint(
            x: (screenPt.x - winFrame.minX) / winFrame.width * canvasSize.width,
            y: (winFrame.maxY - screenPt.y) / winFrame.height * canvasSize.height
        )

        let settings = CatSettings.shared
        if settings.isEditMode {
            let editHit = CatRenderer.hitTestEditOverlay(point: pt)
            win.ignoresMouseEvents = (editHit < 0)
            if editHit == 10 || editHit == 11 {
                NSCursor.pointingHand.set()
                isShowingOpenHand = false
            } else if editHit >= 0 && editHit <= 3 {
                NSCursor.crosshair.set()
                isShowingOpenHand = false
            } else if editHit == 12 {
                if !isShowingOpenHand {
                    NSCursor.openHand.set()
                    isShowingOpenHand = true
                }
            } else {
                resetCursorIfNeeded()
            }
            return
        }

        let catPt = settings.flipHorizontal
            ? CGPoint(x: canvasSize.width - pt.x, y: pt.y)
            : pt
        let showPill = InputEngine.shared.status.needsAttention
        let (zone, isPartner) = CatRenderer.hitTestDuo(
            point: catPt,
            leftPhysics: duoEngine.leftPhysics,
            rightPhysics: duoEngine.rightPhysics,
            showPermissionPill: showPill
        )
        if settings.duoMode {
            duoEngine.leftPhysics.updateTailHover(canvasPoint: CGPoint(x: catPt.x - 4.0, y: catPt.y))
            duoEngine.rightPhysics.updateTailHover(canvasPoint: CGPoint(x: catPt.x - 84.0, y: catPt.y))
        } else {
            duoEngine.leftPhysics.updateTailHover(canvasPoint: catPt)
        }

        // Petting triggers strictly on the buddy's head (routed independently in Duo Mode)!
        if zone == .head {
            if lastHoverWasPartner != isPartner {
                lastHoverCanvasPt = nil
            }
            if let prev = lastHoverCanvasPt {
                let delta = hypot(catPt.x - prev.x, catPt.y - prev.y)
                if delta > 1.2 && delta < 80 {
                    let targetPhysics = isPartner ? duoEngine.rightPhysics : duoEngine.leftPhysics
                    let localPt: CGPoint
                    if settings.duoMode {
                        localPt = CGPoint(x: catPt.x - (isPartner ? 84.0 : 4.0), y: catPt.y)
                    } else {
                        localPt = catPt
                    }
                    targetPhysics.registerPetStroke(canvasPoint: localPt, delta: delta, isHead: true)
                }
            }
            lastHoverCanvasPt = catPt
            lastHoverWasPartner = isPartner
        } else {
            lastHoverCanvasPt = nil
            lastHoverWasPartner = false
        }

        // Smart Click-Through logic (hold Option ⌥ to temporarily unlock Full Click-Through!)
        let optionHeld = NSEvent.modifierFlags.contains(.option)
        if settings.fullClickThrough && !optionHeld {
            // Keep permission pill clickable only if permission isn't granted yet
            win.ignoresMouseEvents = (zone != .permissionPill)
            resetCursorIfNeeded()
        } else {
            let shouldCapture = (zone != .none)
            if win.ignoresMouseEvents == shouldCapture {
                win.ignoresMouseEvents = !shouldCapture
            }
            if zone == .head || zone == .body {
                if !isShowingOpenHand {
                    NSCursor.openHand.set()
                    isShowingOpenHand = true
                }
            } else if zone == .permissionPill {
                NSCursor.pointingHand.set()
                isShowingOpenHand = false
            } else {
                resetCursorIfNeeded()
            }
        }
    }

    private func resetCursorIfNeeded() {
        if isShowingOpenHand {
            NSCursor.arrow.set()
            isShowingOpenHand = false
        }
    }

    override func mouseDown(with event: NSEvent) {
        guard let win = window else { return }
        let screenPt = NSEvent.mouseLocation
        let showPill = InputEngine.shared.status.needsAttention
        let settings = CatSettings.shared
        let canvasSize = CatPhysics.activeCanvasSize

        if let pt = canvasPoint(fromScreenPoint: screenPt) {
            if settings.isEditMode {
                let hit = CatRenderer.hitTestEditOverlay(point: pt)
                if hit == 10 {
                    settings.flipHorizontal.toggle()
                    needsDisplay = true
                    return
                }
                if hit == 11 {
                    settings.isEditMode = false
                    needsDisplay = true
                    return
                }
                if hit >= 0 && hit <= 3 {
                    activeResizeCorner = hit
                    resizeStartFrame = win.frame
                    // Anchor the opposite corner in screen space (AppKit Y is bottom-up)
                    let f = win.frame
                    switch hit {
                    case 0: resizeAnchorScreenPt = CGPoint(x: f.maxX, y: f.minY) // dragging TL -> anchor BR
                    case 1: resizeAnchorScreenPt = CGPoint(x: f.minX, y: f.minY) // dragging TR -> anchor BL
                    case 2: resizeAnchorScreenPt = CGPoint(x: f.maxX, y: f.maxY) // dragging BL -> anchor TR
                    default: resizeAnchorScreenPt = CGPoint(x: f.minX, y: f.maxY) // dragging BR -> anchor TL
                    }
                    return
                }
            }

            let catPt = settings.flipHorizontal
                ? CGPoint(x: canvasSize.width - pt.x, y: pt.y)
                : pt
            let (zone, _) = CatRenderer.hitTestDuo(
                point: catPt,
                leftPhysics: duoEngine.leftPhysics,
                rightPhysics: duoEngine.rightPhysics,
                showPermissionPill: showPill
            )
            if zone == .permissionPill {
                onRequestPermission?()
                return
            }

            // Double-clicking the buddy toggles the interactive resize & flip box!
            if event.clickCount == 2 && (zone == .head || zone == .body || settings.isEditMode) {
                settings.isEditMode.toggle()
                needsDisplay = true
                return
            }
        }

        isDragging = true
        dragStartScreenPt = screenPt
        dragStartWindowOrigin = win.frame.origin
        duoEngine.leftPhysics.setDragging(true, dragDx: 0)
        if settings.duoMode {
            duoEngine.rightPhysics.setDragging(true, dragDx: 0)
        }
        NSCursor.closedHand.set()
    }

    override func mouseDragged(with event: NSEvent) {
        guard let win = window else { return }
        let currentScreenPt = NSEvent.mouseLocation
        let canvasSize = CatPhysics.activeCanvasSize
        if activeResizeCorner >= 0 {
            let dx = abs(currentScreenPt.x - resizeAnchorScreenPt.x)
            let dy = abs(currentScreenPt.y - resizeAnchorScreenPt.y)
            let sx = dx / canvasSize.width
            let sy = dy / canvasSize.height
            let newScale = max(0.45, min(2.50, max(sx, sy)))
            let newW = canvasSize.width * newScale
            let newH = canvasSize.height * newScale
            let originX = (activeResizeCorner == 0 || activeResizeCorner == 2)
                ? (resizeAnchorScreenPt.x - newW)
                : resizeAnchorScreenPt.x
            let originY = (activeResizeCorner == 2 || activeResizeCorner == 3)
                ? (resizeAnchorScreenPt.y - newH)
                : resizeAnchorScreenPt.y
            CatSettings.shared.scale = newScale
            win.setFrame(CGRect(x: originX, y: originY, width: newW, height: newH), display: true)
            needsDisplay = true
            return
        }
        guard isDragging else { return }
        let prevX = win.frame.origin.x
        let newOrigin = CGPoint(
            x: dragStartWindowOrigin.x + (currentScreenPt.x - dragStartScreenPt.x),
            y: dragStartWindowOrigin.y + (currentScreenPt.y - dragStartScreenPt.y)
        )
        let stepDx = newOrigin.x - prevX
        let dragDx = CatSettings.shared.flipHorizontal ? -stepDx : stepDx
        duoEngine.leftPhysics.setDragging(true, dragDx: dragDx)
        if CatSettings.shared.duoMode {
            duoEngine.rightPhysics.setDragging(true, dragDx: dragDx)
        }
        win.setFrameOrigin(newOrigin)
    }

    override func mouseUp(with event: NSEvent) {
        guard let win = window else { return }
        if activeResizeCorner >= 0 {
            activeResizeCorner = -1
            OverlayWindow.saveWindowOrigin(win.frame.origin)
            return
        }
        guard isDragging else { return }
        isDragging = false
        duoEngine.leftPhysics.setDragging(false)
        duoEngine.rightPhysics.setDragging(false)
        NSCursor.openHand.set()
        OverlayWindow.saveWindowOrigin(win.frame.origin)
    }

    override func rightMouseDown(with event: NSEvent) {
        onRightClickMenu?(event)
    }
}

final class OverlayWindow: NSPanel {
    fileprivate static let posXKey = "kkPaw.PosX"
    fileprivate static let posYKey = "kkPaw.PosY"
    fileprivate static let legacyKKcatPosXKey = "KKcat.PosX"
    fileprivate static let legacyKKcatPosYKey = "KKcat.PosY"
    fileprivate static let legacyKuroPosXKey = "KuroCat.PosX"
    fileprivate static let legacyKuroPosYKey = "KuroCat.PosY"

    let catView = CatCanvasView()

    init() {
        let scale = CatSettings.shared.scale
        let canvasSize = CatPhysics.activeCanvasSize
        let size = CGSize(
            width: canvasSize.width * scale,
            height: canvasSize.height * scale
        )
        let origin = OverlayWindow.initialOrigin(for: size)

        super.init(
            contentRect: CGRect(origin: origin, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isMovable = false
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = true
        acceptsMouseMovedEvents = true
        ignoresMouseEvents = true

        applyWindowLevelAndBehavior()
        applyOBSMode()

        catView.frame = CGRect(origin: .zero, size: size)
        catView.autoresizingMask = [.width, .height]
        catView.wantsLayer = true
        catView.layerContentsRedrawPolicy = .onSetNeedsDisplay
        contentView = catView
    }

    func applyOBSMode() {
        let mode = CatSettings.shared.obsCaptureMode
        let hideDesktop = (mode > 0 && CatSettings.shared.obsHideDesktop)
        title = "kkPaw"
        sharingType = .readOnly
        if mode == 2 {
            isOpaque = true
            backgroundColor = NSColor(calibratedRed: 0.0, green: 1.0, blue: 0.0, alpha: 1.0)
        } else {
            isOpaque = false
            backgroundColor = .clear
        }
        if hideDesktop {
            // Tuck behind desktop/all apps while staying rendered so OBS Window Capture stays live!
            level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) - 1)
            collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
            ignoresMouseEvents = true
        } else {
            applyWindowLevelAndBehavior()
        }
        catView.needsDisplay = true
    }

    func applyWindowLevelAndBehavior() {
        if CatSettings.shared.fullScreenOverlay {
            level = .statusBar
            collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        } else {
            level = .floating
            collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        }
    }

    func applyScale(_ newScale: CGFloat) {
        CatSettings.shared.scale = newScale
        let oldFrame = frame
        let canvasSize = CatPhysics.activeCanvasSize
        let newSize = CGSize(
            width: canvasSize.width * newScale,
            height: canvasSize.height * newScale
        )
        // Anchor bottom-center so scaling feels grounded
        let newOrigin = CGPoint(
            x: oldFrame.midX - newSize.width * 0.5,
            y: oldFrame.minY
        )
        setFrame(CGRect(origin: newOrigin, size: newSize), display: true)
        catView.needsDisplay = true
        Self.saveWindowOrigin(newOrigin)
    }

    /// Resizes window width around horizontal center (`midX`) when toggling Duo Mode,
    /// preserving `CatSettings.shared.scale` and clamping cleanly inside the active screen.
    func syncCanvasSizeForDuoMode() {
        let scale = CatSettings.shared.scale
        let canvasSize = CatPhysics.activeCanvasSize
        let oldFrame = frame
        let newSize = CGSize(
            width: canvasSize.width * scale,
            height: canvasSize.height * scale
        )
        var newOrigin = CGPoint(
            x: oldFrame.midX - newSize.width * 0.5,
            y: oldFrame.minY
        )
        if let visible = (screen ?? NSScreen.main)?.visibleFrame {
            let maxX = max(visible.minX, visible.maxX - newSize.width)
            let maxY = max(visible.minY, visible.maxY - newSize.height)
            newOrigin.x = min(max(newOrigin.x, visible.minX), maxX)
            newOrigin.y = min(max(newOrigin.y, visible.minY), maxY)
        }
        setFrame(CGRect(origin: newOrigin, size: newSize), display: true)
        catView.needsDisplay = true
        Self.saveWindowOrigin(newOrigin)
    }

    func resetPosition() {
        let origin = OverlayWindow.defaultOrigin(for: frame.size)
        setFrameOrigin(origin)
        Self.saveWindowOrigin(origin)
    }

    fileprivate static func saveWindowOrigin(_ origin: CGPoint) {
        let d = UserDefaults.standard
        d.set(Double(origin.x), forKey: posXKey)
        d.set(Double(origin.y), forKey: posYKey)
    }

    private static func initialOrigin(for size: CGSize) -> CGPoint {
        let d = UserDefaults.standard
        let savedOrigin: CGPoint?
        if d.object(forKey: posXKey) != nil && d.object(forKey: posYKey) != nil {
            savedOrigin = CGPoint(x: CGFloat(d.double(forKey: posXKey)),
                                  y: CGFloat(d.double(forKey: posYKey)))
        } else if d.object(forKey: legacyKKcatPosXKey) != nil && d.object(forKey: legacyKKcatPosYKey) != nil {
            let migrated = CGPoint(x: CGFloat(d.double(forKey: legacyKKcatPosXKey)),
                                   y: CGFloat(d.double(forKey: legacyKKcatPosYKey)))
            saveWindowOrigin(migrated)
            savedOrigin = migrated
        } else if d.object(forKey: legacyKuroPosXKey) != nil && d.object(forKey: legacyKuroPosYKey) != nil {
            let migrated = CGPoint(x: CGFloat(d.double(forKey: legacyKuroPosXKey)),
                                   y: CGFloat(d.double(forKey: legacyKuroPosYKey)))
            saveWindowOrigin(migrated)
            savedOrigin = migrated
        } else if let legacy = d.persistentDomain(forName: "com.kang.kkcat"),
                  let x = (legacy[legacyKKcatPosXKey] as? NSNumber)?.doubleValue ?? (legacy[legacyKuroPosXKey] as? NSNumber)?.doubleValue,
                  let y = (legacy[legacyKKcatPosYKey] as? NSNumber)?.doubleValue ?? (legacy[legacyKuroPosYKey] as? NSNumber)?.doubleValue {
            let migrated = CGPoint(x: CGFloat(x), y: CGFloat(y))
            saveWindowOrigin(migrated)
            savedOrigin = migrated
        } else {
            savedOrigin = nil
        }

        if let saved = savedOrigin {
            // Ensure saved origin is still on a connected display
            let rect = CGRect(origin: saved, size: size)
            if NSScreen.screens.contains(where: { $0.frame.intersects(rect) }) {
                return saved
            }
        }
        return defaultOrigin(for: size)
    }

    private static func defaultOrigin(for size: CGSize) -> CGPoint {
        let screen = NSScreen.main?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        return CGPoint(
            x: screen.maxX - size.width - 28,
            y: screen.minY + 18
        )
    }
}
