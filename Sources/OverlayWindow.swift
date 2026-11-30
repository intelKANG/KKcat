import Foundation
import AppKit

private struct RenderedPose {
    struct Appearance: Equatable {
        let duoMode: Bool
        let coat: CatCoatTheme
        let partnerCoat: CatCoatTheme
        let keyboard: KeyboardTheme
        let marqueeMode: KeyboardMarqueeMode
        let eyes: EyeColorTheme
        let partnerEyes: EyeColorTheme
        let showsLegends: Bool
        let size: CGSize
        let scale: CGFloat
        let flipped: Bool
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
    let mousePressMiddle: CGFloat
    let pawOnMouse: Bool
    let musicHeadphoneIntensity: CGFloat
    let musicBeatPhase: CGFloat
    let scruffSwingY: CGFloat
    let scruffDizzyIntensity: CGFloat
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
    let partnerMusicHeadphoneIntensity: CGFloat
    let partnerMusicBeatPhase: CGFloat
    let partnerScruffSwingY: CGFloat
    let partnerScruffDizzyIntensity: CGFloat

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
            marqueeMode: settings.marqueeMode,
            eyes: settings.eyeTheme,
            partnerEyes: settings.partnerEyeTheme,
            showsLegends: settings.showKeyLegends,
            size: size,
            scale: settings.scale,
            flipped: settings.flipHorizontal,
            showEditControls: settings.isEditMode,
            englishLabels: settings.isEnglish,
            showPermissionPill: status.needsAttention,
            permissionPillText: status.permissionPillText
        )
        duoInteractionActive = duoMode && duoEngine.isInteractionActive
        let leftHasMusicNotes = !physics.musicNotes.isEmpty
        let rightHasMusicNotes = duoMode && !partner.musicNotes.isEmpty
        let leftEffects = physics.isMarqueeAnimating || !physics.sparkles.isEmpty
            || !physics.floatingKeycaps.isEmpty || !physics.keyGlow.isEmpty
            || physics.angerIntensity.value > 0.02 || physics.dizzyIntensity.value > 0.02
            || physics.scruffDrag.value > 0.02 || physics.scruffDizzyIntensity.value > 0.02
            || physics.isSoloPlaying || leftHasMusicNotes
        let rightEffects = duoMode && (!partner.sparkles.isEmpty
            || partner.angerIntensity.value > 0.02 || partner.dizzyIntensity.value > 0.02
            || partner.scruffDrag.value > 0.02 || partner.scruffDizzyIntensity.value > 0.02
            || partner.isSoloPlaying || rightHasMusicNotes)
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
        mousePressMiddle = physics.mousePressMiddle.value
        pawOnMouse = physics.leftPawOnMouse
        musicHeadphoneIntensity = physics.musicHeadphoneIntensity.value
        musicBeatPhase = physics.musicHeadphoneIntensity.value > 0.02 ? physics.musicBeatPhase : 0
        scruffSwingY = physics.scruffSwingY.value
        scruffDizzyIntensity = physics.scruffDizzyIntensity.value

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
            partnerMusicHeadphoneIntensity = partner.musicHeadphoneIntensity.value
            partnerMusicBeatPhase = partner.musicHeadphoneIntensity.value > 0.02 ? partner.musicBeatPhase : 0
            partnerScruffSwingY = partner.scruffSwingY.value
            partnerScruffDizzyIntensity = partner.scruffDizzyIntensity.value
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
            partnerMusicHeadphoneIntensity = 0
            partnerMusicBeatPhase = 0
            partnerScruffSwingY = 0
            partnerScruffDizzyIntensity = 0
        }
    }

    func visiblyDiffers(from previous: RenderedPose) -> Bool {
        if appearance != previous.appearance || hasEffects || previous.hasEffects
            || duoInteractionActive || previous.duoInteractionActive
            || pawOnMouse != previous.pawOnMouse { return true }
        if musicHeadphoneIntensity > 0.02 && abs(musicBeatPhase - previous.musicBeatPhase) >= 0.015 {
            return true
        }
        if appearance.duoMode && partnerMusicHeadphoneIntensity > 0.02
            && abs(partnerMusicBeatPhase - previous.partnerMusicBeatPhase) >= 0.015 {
            return true
        }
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
        movement = max(
            movement,
            abs(mousePressMiddle - previous.mousePressMiddle) * 16,
            abs(musicHeadphoneIntensity - previous.musicHeadphoneIntensity) * 24,
            abs(musicBeatPhase - previous.musicBeatPhase) * 4.0,
            abs(scruffSwingY - previous.scruffSwingY) * 20,
            abs(scruffDizzyIntensity - previous.scruffDizzyIntensity) * 24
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
            movement = max(
                movement,
                partnerMovement,
                abs(partnerMusicHeadphoneIntensity - previous.partnerMusicHeadphoneIntensity) * 24,
                abs(partnerMusicBeatPhase - previous.partnerMusicBeatPhase) * 4.0,
                abs(partnerScruffSwingY - previous.partnerScruffSwingY) * 20,
                abs(partnerScruffDizzyIntensity - previous.partnerScruffDizzyIntensity) * 24
            )
        }
        let activeSize = appearance.duoMode ? CatPhysics.duoCanvasSize : CatPhysics.soloCanvasSize
        let scale = max(appearance.size.width / activeSize.width,
                        appearance.size.height / activeSize.height)
        return movement * scale >= 0.07
    }
}

final class CatCanvasView: NSView {
    let duoEngine = DuoEngine()
    var physics: CatPhysics { duoEngine.leftPhysics }
    var onRequestPermission: (() -> Void)?
    var onRightClickMenu: ((NSEvent) -> Void)?
    var onWakeActive: (() -> Void)?

    private var lastHoverCanvasPt: CGPoint?
    private var lastHoverWasPartner = false
    private var lastBodyHoverPt: CGPoint?
    private var bodyStrokeAccumulator: CGFloat = 0
    private var lastBodyInteractTime: CFTimeInterval = 0
    private var wasCursorInsideWindow = false
    private var isDragging = false
    private var activeResizeCorner: Int = -1 // -1 = none, 0=TL, 1=TR, 2=BL, 3=BR
    private var resizeAnchorScreenPt: CGPoint = .zero
    private var resizeStartFrame: CGRect = .zero
    private var dragStartScreenPt: CGPoint = .zero
    private var dragStartWindowOrigin: CGPoint = .zero
    private var hasCustomCursor = false
    private var lastDrawnPose: RenderedPose?
    private var bitmapCtxs: [CGContext?] = [nil, nil]
    private var bitmapBufferIndex: Int = 0
    private var bitmapSize: (Int, Int) = (0, 0)
    private var bitmapColorSpaceName: CFString?
    private static let fallbackColorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

    var isDraggingOrResizing: Bool { isDragging || activeResizeCorner >= 0 }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }
    override var acceptsFirstResponder: Bool { false }
    override var wantsUpdateLayer: Bool { true }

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
        layer?.isOpaque = false
        layer?.backgroundColor = CGColor.clear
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

    override func updateLayer() {
        guard let layer = self.layer else { return }
        let backingScale = window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2.0
        let pw = max(1, Int(round(bounds.width * backingScale)))
        let ph = max(1, Int(round(bounds.height * backingScale)))
        let targetColorSpace = window?.colorSpace?.cgColorSpace
            ?? NSScreen.main?.colorSpace?.cgColorSpace
            ?? Self.fallbackColorSpace
        let targetCSName = targetColorSpace.name

        if bitmapSize != (pw, ph) || bitmapColorSpaceName != targetCSName {
            bitmapCtxs = [nil, nil]
            bitmapSize = (pw, ph)
            bitmapColorSpaceName = targetCSName
        }

        let bufIdx = bitmapBufferIndex
        bitmapBufferIndex = 1 - bufIdx

        if bitmapCtxs[bufIdx] == nil {
            let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
            bitmapCtxs[bufIdx] = CGContext(
                data: nil,
                width: pw,
                height: ph,
                bitsPerComponent: 8,
                bytesPerRow: pw * 4,
                space: targetColorSpace,
                bitmapInfo: bitmapInfo
            )
        }

        guard let ctx = bitmapCtxs[bufIdx] else { return }
        ctx.clear(CGRect(x: 0, y: 0, width: pw, height: ph))

        let canvasSize = CatPhysics.activeCanvasSize
        guard canvasSize.width > 0, canvasSize.height > 0 else { return }

        ctx.saveGState()
        ctx.translateBy(x: 0, y: CGFloat(ph))
        ctx.scaleBy(x: CGFloat(pw) / canvasSize.width, y: -(CGFloat(ph) / canvasSize.height))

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

        layer.contentsScale = backingScale
        layer.contents = ctx.makeImage()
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

    private func setCustomCursor(_ cursor: NSCursor) {
        cursor.set()
        hasCustomCursor = true
    }

    private func resetCursorIfNeeded() {
        if hasCustomCursor {
            NSCursor.arrow.set()
            hasCustomCursor = false
        }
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
            if !wasCursorInsideWindow && win.ignoresMouseEvents && !hasCustomCursor {
                return
            }
            wasCursorInsideWindow = false
            lastHoverCanvasPt = nil
            lastHoverWasPartner = false
            lastBodyHoverPt = nil
            bodyStrokeAccumulator = 0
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
            lastBodyHoverPt = nil
            bodyStrokeAccumulator = 0
            let editHit = CatRenderer.hitTestEditOverlay(point: pt)
            win.ignoresMouseEvents = (editHit < 0)
            if editHit == 10 || editHit == 11 || editHit == 13 {
                setCustomCursor(.pointingHand)
            } else if editHit >= 0 && editHit <= 3 {
                setCustomCursor(.crosshair)
            } else if editHit == 12 {
                setCustomCursor(.openHand)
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

        // Body-stroke playful interaction works in BOTH fullClickThrough and normal modes!
        if zone == .body {
            if let prev = lastBodyHoverPt {
                let delta = hypot(catPt.x - prev.x, catPt.y - prev.y)
                if delta > 1.2 && delta < 80 {
                    bodyStrokeAccumulator += delta
                    let now = CACurrentMediaTime()
                    if bodyStrokeAccumulator >= 55.0 && (now - lastBodyInteractTime) >= 3.5 {
                        bodyStrokeAccumulator = 0
                        lastBodyInteractTime = now
                        if settings.duoMode {
                            duoEngine.triggerRandomInteraction()
                        } else {
                            physics.triggerSoloPlayInteraction()
                        }
                        onWakeActive?()
                        needsDisplay = true
                    }
                }
            }
            lastBodyHoverPt = catPt
        } else {
            lastBodyHoverPt = nil
            bodyStrokeAccumulator = 0
        }

        // Smart Click-Through & Lock Position logic (hold Option ⌥ to temporarily unlock!)
        let optionHeld = NSEvent.modifierFlags.contains(.option)
        if settings.fullClickThrough && !optionHeld {
            // Keep permission pill clickable only if permission isn't granted yet
            win.ignoresMouseEvents = (zone != .permissionPill)
            if zone == .permissionPill {
                setCustomCursor(.pointingHand)
            } else {
                resetCursorIfNeeded()
            }
        } else {
            let shouldCapture = (zone != .none)
            if win.ignoresMouseEvents == shouldCapture {
                win.ignoresMouseEvents = !shouldCapture
            }
            let locked = settings.lockPosition && !optionHeld
            if zone == .head || (zone == .body && !locked) {
                setCustomCursor(.openHand)
            } else if zone == .permissionPill {
                setCustomCursor(.pointingHand)
            } else {
                resetCursorIfNeeded()
            }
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
                    updateHoverAndClickThrough()
                    return
                }
                if hit == 13 {
                    (win as? OverlayWindow)?.applyScale(1.0)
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

            // Double-clicking the buddy triggers a playful interaction (Duo interaction or Solo playful hop/wave)!
            if event.clickCount == 2 && !settings.isEditMode && (zone == .head || zone == .body) {
                if settings.duoMode {
                    duoEngine.triggerRandomInteraction()
                } else {
                    physics.triggerSoloPlayInteraction()
                }
                onWakeActive?()
                needsDisplay = true
                return
            }
        }

        let optionHeld = event.modifierFlags.contains(.option) || NSEvent.modifierFlags.contains(.option)
        if settings.lockPosition && !settings.isEditMode && !optionHeld {
            return
        }

        isDragging = true
        dragStartScreenPt = screenPt
        dragStartWindowOrigin = win.frame.origin
        duoEngine.setDragging(true, dragDx: 0, dragDy: 0)
        setCustomCursor(.closedHand)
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
        let prevOrigin = win.frame.origin
        let newOrigin = CGPoint(
            x: dragStartWindowOrigin.x + (currentScreenPt.x - dragStartScreenPt.x),
            y: dragStartWindowOrigin.y + (currentScreenPt.y - dragStartScreenPt.y)
        )
        let stepDx = newOrigin.x - prevOrigin.x
        let stepDy = newOrigin.y - prevOrigin.y
        let dragDx = CatSettings.shared.flipHorizontal ? -stepDx : stepDx
        duoEngine.setDragging(true, dragDx: dragDx, dragDy: stepDy)
        win.setFrameOrigin(newOrigin)
    }

    override func mouseUp(with event: NSEvent) {
        guard let win = window else { return }
        if activeResizeCorner >= 0 {
            activeResizeCorner = -1
            OverlayWindow.saveWindowOrigin(win.frame.origin)
            updateHoverAndClickThrough()
            return
        }
        guard isDragging else { return }
        isDragging = false
        duoEngine.setDragging(false)
        setCustomCursor(.openHand)
        OverlayWindow.saveWindowOrigin(win.frame.origin)
    }

    override func rightMouseDown(with event: NSEvent) {
        onRightClickMenu?(event)
    }

    override func magnify(with event: NSEvent) {
        let settings = CatSettings.shared
        guard !settings.lockPosition || settings.isEditMode else {
            super.magnify(with: event)
            return
        }
        let factor = max(0.75, min(1.35, 1.0 + event.magnification))
        let newScale = settings.scale * factor
        (window as? OverlayWindow)?.applyScale(newScale)
    }

    override func scrollWheel(with event: NSEvent) {
        // Ignore inertial momentum phase so zooming stops crisply when fingers lift
        guard event.momentumPhase.isEmpty else { return }
        let settings = CatSettings.shared
        guard settings.isEditMode || event.modifierFlags.contains(.option) else {
            super.scrollWheel(with: event)
            return
        }
        let rawDelta = event.hasPreciseScrollingDeltas
            ? event.scrollingDeltaY * 0.004
            : event.scrollingDeltaY * 0.03
        guard abs(rawDelta) > 0.0005 else { return }
        let newScale = settings.scale * (1.0 + rawDelta)
        (window as? OverlayWindow)?.applyScale(newScale)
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

        title = "kkPaw"
        sharingType = .readOnly
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isMovable = false
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = true
        acceptsMouseMovedEvents = true
        ignoresMouseEvents = true

        applyWindowLevelAndBehavior()
        applyEffectiveOpacity(hiddenByFullscreen: false)

        catView.frame = CGRect(origin: .zero, size: size)
        catView.autoresizingMask = [.width, .height]
        catView.wantsLayer = true
        catView.layerContentsRedrawPolicy = .onSetNeedsDisplay
        contentView = catView
    }

    func applyEffectiveOpacity(hiddenByFullscreen: Bool = false) {
        let clamped = max(0.3, min(1.0, CatSettings.shared.windowOpacity))
        alphaValue = hiddenByFullscreen ? 0.0 : CGFloat(clamped)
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
        let clampedScale = max(0.45, min(2.50, newScale))
        CatSettings.shared.scale = clampedScale
        let oldFrame = frame
        let canvasSize = CatPhysics.activeCanvasSize
        let newSize = CGSize(
            width: canvasSize.width * clampedScale,
            height: canvasSize.height * clampedScale
        )
        // Anchor bottom-center so scaling feels grounded, clamped inside active screen
        var newOrigin = CGPoint(
            x: oldFrame.midX - newSize.width * 0.5,
            y: oldFrame.minY
        )
        if let vis = (screen ?? Self.screenContainingMouse() ?? NSScreen.main)?.visibleFrame {
            newOrigin.x = max(vis.minX, min(vis.maxX - newSize.width, newOrigin.x))
            newOrigin.y = max(vis.minY, min(vis.maxY - newSize.height, newOrigin.y))
        }
        setFrame(CGRect(origin: newOrigin, size: newSize), display: true)
        catView.needsDisplay = true
        Self.saveWindowOrigin(newOrigin)
    }

    /// Resizes window width when toggling Duo Mode while preserving right/left margin near screen edges
    /// (or resizing around `midX` in the middle) and clamping strictly within `screen.visibleFrame`.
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
        if let vis = (screen ?? Self.screenContainingMouse() ?? NSScreen.main)?.visibleFrame {
            let rightMargin = vis.maxX - oldFrame.maxX
            let leftMargin = oldFrame.minX - vis.minX
            if rightMargin >= -4 && rightMargin <= 64 && rightMargin <= leftMargin {
                newOrigin.x = vis.maxX - newSize.width - max(0, rightMargin)
            } else if leftMargin >= -4 && leftMargin <= 64 {
                newOrigin.x = vis.minX + max(0, leftMargin)
            }
            newOrigin.x = max(vis.minX, min(vis.maxX - newSize.width, newOrigin.x))
            newOrigin.y = max(vis.minY, min(vis.maxY - newSize.height, newOrigin.y))
        }
        setFrame(CGRect(origin: newOrigin, size: newSize), display: true)
        catView.needsDisplay = true
        Self.saveWindowOrigin(newOrigin)
    }

    /// Ensures at least 60% of the window lies within some connected `NSScreen.visibleFrame`;
    /// if not (e.g. external monitor unplugged or resolution changed), clamps onto mouse/main screen and saves.
    func clampToVisibleScreens() {
        let current = frame
        if Self.isSufficientlyVisibleOnAnyScreen(current) {
            return
        }
        guard let targetScreen = Self.screenContainingMouse() ?? screen ?? NSScreen.main ?? NSScreen.screens.first else {
            return
        }
        let vis = targetScreen.visibleFrame
        let clampedOrigin = CGPoint(
            x: max(vis.minX, min(vis.maxX - current.width, current.origin.x)),
            y: max(vis.minY, min(vis.maxY - current.height, current.origin.y))
        )
        setFrameOrigin(clampedOrigin)
        catView.needsDisplay = true
        Self.saveWindowOrigin(clampedOrigin)
    }

    func resetPosition() {
        let targetScreen = Self.screenContainingMouse() ?? screen ?? NSScreen.main ?? NSScreen.screens.first
        let origin = Self.defaultOrigin(for: frame.size, on: targetScreen)
        setFrameOrigin(origin)
        catView.needsDisplay = true
        Self.saveWindowOrigin(origin)
    }

    fileprivate static func saveWindowOrigin(_ origin: CGPoint) {
        let d = UserDefaults.standard
        d.set(Double(origin.x), forKey: posXKey)
        d.set(Double(origin.y), forKey: posYKey)
    }

    private static func screenContainingMouse() -> NSScreen? {
        let mouseLoc = NSEvent.mouseLocation
        if let exact = NSScreen.screens.first(where: { $0.frame.contains(mouseLoc) }) {
            return exact
        }
        return NSScreen.screens.first(where: { $0.frame.insetBy(dx: -1, dy: -1).contains(mouseLoc) })
    }

    private static func isSufficientlyVisibleOnAnyScreen(_ rect: CGRect) -> Bool {
        for s in NSScreen.screens {
            let vis = s.visibleFrame
            let maxPossibleArea = max(1.0, min(rect.width, vis.width) * min(rect.height, vis.height))
            let inter = rect.intersection(vis)
            if !inter.isNull && (inter.width * inter.height) >= maxPossibleArea * 0.60 {
                return true
            }
        }
        return false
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
            let rect = CGRect(origin: saved, size: size)
            if isSufficientlyVisibleOnAnyScreen(rect) {
                return saved
            }
        }
        return defaultOrigin(for: size)
    }

    private static func defaultOrigin(for size: CGSize, on targetScreen: NSScreen? = nil) -> CGPoint {
        let vis = (targetScreen ?? screenContainingMouse() ?? NSScreen.main ?? NSScreen.screens.first)?.visibleFrame
            ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        let rawX = vis.maxX - size.width - 28
        let rawY = vis.minY + 18
        return CGPoint(
            x: max(vis.minX, min(vis.maxX - size.width, rawX)),
            y: max(vis.minY, min(vis.maxY - size.height, rawY))
        )
    }
}
