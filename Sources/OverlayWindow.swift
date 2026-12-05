import Foundation
import AppKit
import QuartzCore

private struct SublayerSliceGeometry: Equatable {
    let frame: CGRect
    let pixelOriginX: Int
    let pixelOriginY: Int
    let pixelWidth: Int
    let pixelHeight: Int
    let devScaleX: CGFloat
    let devScaleY: CGFloat

    static func compute(
        subRect: CGRect,
        canvasSize: CGSize,
        fullPW: Int,
        fullPH: Int,
        backingScale: CGFloat
    ) -> SublayerSliceGeometry {
        let devScaleX = CGFloat(fullPW) / max(1, canvasSize.width)
        let devScaleY = CGFloat(fullPH) / max(1, canvasSize.height)
        let px0 = max(0, min(fullPW - 1, Int(floor(subRect.minX * devScaleX))))
        let py0 = max(0, min(fullPH - 1, Int(floor(subRect.minY * devScaleY))))
        let px1 = max(px0 + 1, min(fullPW, Int(ceil(subRect.maxX * devScaleX))))
        let py1 = max(py0 + 1, min(fullPH, Int(ceil(subRect.maxY * devScaleY))))
        let subPW = px1 - px0
        let subPH = py1 - py0
        let invScale = 1.0 / max(1.0, backingScale)
        let frame = CGRect(
            x: CGFloat(px0) * invScale,
            y: CGFloat(py0) * invScale,
            width: CGFloat(subPW) * invScale,
            height: CGFloat(subPH) * invScale
        )
        return SublayerSliceGeometry(
            frame: frame,
            pixelOriginX: px0,
            pixelOriginY: py0,
            pixelWidth: subPW,
            pixelHeight: subPH,
            devScaleX: devScaleX,
            devScaleY: devScaleY
        )
    }
}

private final class SublayerBitmapPool {
    private var ctxs: [CGContext?] = [nil, nil]
    private var bufferIndex: Int = 0
    private var bitmapSize: (Int, Int) = (0, 0)
    private var colorSpaceName: CFString?

    func releaseBuffers() {
        ctxs = [nil, nil]
        bitmapSize = (0, 0)
        colorSpaceName = nil
    }

    func releaseIfMismatched(pixelWidth pw: Int, pixelHeight ph: Int, colorSpaceName csName: CFString?) {
        if bitmapSize != (0, 0) && (bitmapSize != (pw, ph) || colorSpaceName != csName) {
            releaseBuffers()
        }
    }

    func drawImage(
        geometry: SublayerSliceGeometry,
        colorSpace: CGColorSpace,
        drawBlock: (CGContext) -> Void
    ) -> CGImage? {
        let pw = geometry.pixelWidth
        let ph = geometry.pixelHeight
        let csName = colorSpace.name

        if bitmapSize != (pw, ph) || colorSpaceName != csName {
            ctxs = [nil, nil]
            bitmapSize = (pw, ph)
            colorSpaceName = csName
        }

        let bufIdx = bufferIndex
        bufferIndex = 1 - bufIdx

        if ctxs[bufIdx] == nil {
            let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
            let bytesPerRow = ((pw * 4) + 63) & ~63
            ctxs[bufIdx] = CGContext(
                data: nil,
                width: pw,
                height: ph,
                bitsPerComponent: 8,
                bytesPerRow: bytesPerRow,
                space: colorSpace,
                bitmapInfo: bitmapInfo
            )
        }

        guard let ctx = ctxs[bufIdx] else { return nil }
        ctx.clear(CGRect(x: 0, y: 0, width: pw, height: ph))

        let snappedSubMinX = CGFloat(geometry.pixelOriginX) / geometry.devScaleX
        let snappedSubMinY = CGFloat(geometry.pixelOriginY) / geometry.devScaleY

        ctx.saveGState()
        ctx.translateBy(x: 0, y: CGFloat(ph))
        ctx.scaleBy(x: geometry.devScaleX, y: -geometry.devScaleY)
        ctx.translateBy(x: -snappedSubMinX, y: -snappedSubMinY)
        drawBlock(ctx)
        ctx.restoreGState()

        return ctx.makeImage()
    }
}

private struct DeskPose {
    struct StaticState: Equatable {
        let keyboardTheme: KeyboardTheme
        let eyeTheme: EyeColorTheme
        let showLegends: Bool
        let usesTrackpad: Bool
        let duoMode: Bool
        let duoSpacing: DuoSpacing
        let flipped: Bool
        let size: CGSize
        let pixelW: Int
        let pixelH: Int
        let colorSpaceName: CFString?
        let marqueeMode: KeyboardMarqueeMode
        let isMarqueeAnimating: Bool
        let leftPawOnMouse: Bool
        let christmasDeskDecorActive: Bool
        let treeOrnamentStage: Int
        let snowDustBucket: Int
        let festiveDeskPhaseBucket: Int
    }

    let staticState: StaticState
    let hasKeyGlow: Bool
    let marqueePhase: CGFloat
    let mouseOffset: CGPoint
    let mousePressLeft: CGFloat
    let mousePressRight: CGFloat
    let mousePressMiddle: CGFloat

    init(
        physics: CatPhysics,
        settings: CatSettings,
        size: CGSize,
        pixelSize: (Int, Int),
        colorSpaceName: CFString?
    ) {
        let animatingMarquee = physics.isMarqueeAnimating
        let stage = ChristmasStageController.shared
        let decorActive = settings.effectiveChristmasActive && settings.christmasDeskDecor
        staticState = StaticState(
            keyboardTheme: settings.keyboardTheme,
            eyeTheme: settings.eyeTheme,
            showLegends: settings.showKeyLegends,
            usesTrackpad: settings.effectiveUsesTrackpad,
            duoMode: settings.duoMode,
            duoSpacing: settings.duoSpacing,
            flipped: settings.flipHorizontal,
            size: size,
            pixelW: pixelSize.0,
            pixelH: pixelSize.1,
            colorSpaceName: colorSpaceName,
            marqueeMode: settings.marqueeMode,
            isMarqueeAnimating: animatingMarquee,
            leftPawOnMouse: physics.leftPawOnMouse,
            christmasDeskDecorActive: decorActive,
            treeOrnamentStage: decorActive ? stage.treeOrnamentStage : 0,
            snowDustBucket: decorActive ? Int((stage.snowAccumulation * 20).rounded()) : 0,
            festiveDeskPhaseBucket: stage.deskAnimationBucket
        )
        hasKeyGlow = !physics.keyGlow.isEmpty
        marqueePhase = animatingMarquee ? physics.marqueePhase : 0
        mouseOffset = physics.mouseOffset.point
        mousePressLeft = physics.mousePressLeft.value
        mousePressRight = physics.mousePressRight.value
        mousePressMiddle = physics.mousePressMiddle.value
    }

    func visiblyDiffers(from previous: DeskPose) -> Bool {
        if staticState != previous.staticState { return true }
        if hasKeyGlow || previous.hasKeyGlow { return true }
        if (staticState.isMarqueeAnimating || previous.staticState.isMarqueeAnimating)
            && abs(marqueePhase - previous.marqueePhase) >= 0.001 {
            return true
        }
        if hypot(mouseOffset.x - previous.mouseOffset.x, mouseOffset.y - previous.mouseOffset.y) >= 0.15 {
            return true
        }
        let pressDelta = max(
            abs(mousePressLeft - previous.mousePressLeft),
            max(abs(mousePressRight - previous.mousePressRight),
                abs(mousePressMiddle - previous.mousePressMiddle))
        )
        return pressDelta >= 0.02
    }
}

private struct BuddyPose {
    struct StaticState: Equatable {
        let duoMode: Bool
        let duoSpacing: DuoSpacing
        let isRightBuddy: Bool
        let coat: CatCoatTheme
        let eyeTheme: EyeColorTheme
        let hat: CatHat
        let accessory: CatAccessory
        let flipped: Bool
        let size: CGSize
        let pixelW: Int
        let pixelH: Int
        let colorSpaceName: CFString?
        let pawOnMouse: Bool
        let leftPawTyping: Bool
        let rightPawTyping: Bool
        let hasOverriddenLeftPaw: Bool
        let hasOverriddenRightPaw: Bool
        let isHappyClosedEyes: Bool
        let isBlissfulSquint: Bool
        let christmasActive: Bool
        let christmasInteractions: Bool
    }

    let staticState: StaticState
    let viewScale: CGFloat
    let hasEffects: Bool
    let head: CGPoint
    let bodyShiftX: CGFloat
    let bodySquash: CGFloat
    let bodyTilt: CGFloat
    let tail: CGPoint
    let tailBend: CGPoint
    let leftPaw: CGPoint
    let rightPaw: CGPoint
    let hindFoot: CGPoint
    let hindFootActive: CGFloat
    let eyeClosure: CGFloat
    let pupilScale: CGFloat
    let huntIntensity: CGFloat
    let earFold: CGFloat
    let earTwitch: CGFloat
    let yawn: CGFloat
    let lie: CGFloat
    let headTurn: CGPoint
    let headTilt: CGFloat
    let eyeGaze: CGPoint
    let musicHeadphoneIntensity: CGFloat
    let musicBeatPhase: CGFloat
    let scruffSwingY: CGFloat
    let scruffDizzyIntensity: CGFloat
    let bellyUpBlend: CGFloat
    let snackMunchPhase: CGFloat
    let snackCheekPuff: CGFloat
    let accessoryJigglePhase: CGFloat

    init(
        physics: CatPhysics,
        coat: CatCoatTheme,
        eyeTheme: EyeColorTheme,
        hat: CatHat,
        accessory: CatAccessory,
        duoMode: Bool,
        duoSpacing: DuoSpacing,
        isRightBuddy: Bool,
        flipped: Bool,
        christmasActive: Bool,
        christmasInteractions: Bool,
        size: CGSize,
        pixelSize: (Int, Int),
        colorSpaceName: CFString?
    ) {
        staticState = StaticState(
            duoMode: duoMode,
            duoSpacing: duoSpacing,
            isRightBuddy: isRightBuddy,
            coat: coat,
            eyeTheme: eyeTheme,
            hat: hat,
            accessory: accessory,
            flipped: flipped,
            size: size,
            pixelW: pixelSize.0,
            pixelH: pixelSize.1,
            colorSpaceName: colorSpaceName,
            pawOnMouse: physics.leftPawOnMouse,
            leftPawTyping: physics.leftPawTyping,
            rightPawTyping: physics.rightPawTyping,
            hasOverriddenLeftPaw: duoMode && physics.duoPawOverride.left != nil,
            hasOverriddenRightPaw: duoMode && physics.duoPawOverride.right != nil,
            isHappyClosedEyes: physics.isHappyClosedEyes,
            isBlissfulSquint: physics.isBlissfulSquint,
            christmasActive: christmasActive,
            christmasInteractions: christmasInteractions
        )

        let activeSize = duoMode ? CGSize(width: 368.0 + duoSpacing.points, height: 320.0) : CatPhysics.soloCanvasSize
        viewScale = max(size.width / activeSize.width, size.height / activeSize.height)

        let effectiveAnger = physics.angerIntensity.value + physics.duoAngerBoost
        hasEffects = !physics.sparkles.isEmpty
            || !physics.musicNotes.isEmpty
            || physics.isSoloPlaying
            || physics.crossEyeAmount > 0.01
            || physics.bellyUpBlend > 0.005
            || physics.snackCheekPuff > 0.005
            || effectiveAnger > 0.02
            || physics.dizzyIntensity.value > 0.02
            || physics.scruffDrag.value > 0.02
            || physics.scruffDizzyIntensity.value > 0.02

        head = CatRenderer.headPosition(physics, coat: coat)
        bodyShiftX = physics.bodyShiftX.value
        bodySquash = physics.bodySquash.value
        bodyTilt = physics.bodyTilt.value
        let tailCurve = CatRenderer.tailCurve(physics)
        tail = tailCurve.tip
        tailBend = tailCurve.control2
        leftPaw = physics.leftPaw.point
        rightPaw = physics.rightPaw.point
        hindFoot = physics.hindFoot.point
        hindFootActive = physics.hindFootActive.value
        eyeClosure = physics.effectiveEyeClosure
        pupilScale = physics.pupilScale.value
        huntIntensity = min(1.0, physics.huntIntensity.value + physics.duoHuntBoost)
        earFold = min(1.0, physics.earFold.value + physics.duoEarFoldBoost)
        earTwitch = physics.earTwitch.value
        yawn = physics.yawnAmount
        lie = physics.lieIntensity.value
        headTurn = CGPoint(x: physics.duoHeadYawOverride ?? physics.headYaw.value, y: physics.headPitch.value)
        headTilt = physics.duoHeadTiltOverride ?? physics.headTilt.value
        eyeGaze = physics.eyeGaze.point
        musicHeadphoneIntensity = physics.musicHeadphoneIntensity.value
        musicBeatPhase = physics.musicHeadphoneIntensity.value > 0.02 ? physics.musicBeatPhase : 0
        scruffSwingY = physics.scruffSwingY.value
        scruffDizzyIntensity = physics.scruffDizzyIntensity.value
        bellyUpBlend = physics.bellyUpBlend
        snackMunchPhase = physics.snackMunchPhase
        snackCheekPuff = physics.snackCheekPuff
        accessoryJigglePhase = physics.accessoryJigglePhase
    }

    func visiblyDiffers(from previous: BuddyPose) -> Bool {
        if staticState != previous.staticState || hasEffects || previous.hasEffects {
            return true
        }
        if musicHeadphoneIntensity > 0.02 && abs(musicBeatPhase - previous.musicBeatPhase) >= 0.02 {
            return true
        }
        func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }
        let footWeight = max(hindFootActive, previous.hindFootActive)
        var movement = max(
            distance(head, previous.head),
            abs(bodyShiftX - previous.bodyShiftX),
            abs(bodySquash - previous.bodySquash) * 28,
            abs(bodyTilt - previous.bodyTilt) * 40,
            distance(tail, previous.tail),
            distance(tailBend, previous.tailBend),
            distance(leftPaw, previous.leftPaw),
            distance(rightPaw, previous.rightPaw),
            distance(hindFoot, previous.hindFoot) * footWeight,
            abs(hindFootActive - previous.hindFootActive) * 32,
            abs(eyeClosure - previous.eyeClosure) * 40,
            abs(pupilScale - previous.pupilScale) * 14,
            abs(huntIntensity - previous.huntIntensity) * 36,
            abs(earFold - previous.earFold) * 22,
            abs(earTwitch - previous.earTwitch) * 18
        )
        movement = max(
            movement,
            abs(yawn - previous.yawn) * 30,
            abs(lie - previous.lie) * 62,
            distance(headTurn, previous.headTurn) * 24,
            abs(headTilt - previous.headTilt) * 52,
            distance(eyeGaze, previous.eyeGaze) * 10,
            abs(musicHeadphoneIntensity - previous.musicHeadphoneIntensity) * 24,
            abs(musicBeatPhase - previous.musicBeatPhase) * 4.0,
            abs(scruffSwingY - previous.scruffSwingY) * 20,
            abs(scruffDizzyIntensity - previous.scruffDizzyIntensity) * 24,
            abs(bellyUpBlend - previous.bellyUpBlend) * 80,
            abs(snackMunchPhase - previous.snackMunchPhase) * 18,
            abs(snackCheekPuff - previous.snackCheekPuff) * 40,
            abs(accessoryJigglePhase - previous.accessoryJigglePhase) * 8.0
        )
        return movement * viewScale >= 0.14
    }
}

private struct OverlayPose {
    struct StaticState: Equatable {
        let duoMode: Bool
        let duoSpacing: DuoSpacing
        let flipped: Bool
        let coat: CatCoatTheme
        let partnerCoat: CatCoatTheme
        let size: CGSize
        let scale: CGFloat
        let pixelW: Int
        let pixelH: Int
        let colorSpaceName: CFString?
        let isEditMode: Bool
        let language: String
        let showPermissionPill: Bool
        let permissionPillText: String
        let christmasActive: Bool
        let christmasSnow: Bool
        let giftPhase: InteractiveGiftPhase
        let activeGiftPrize: ChristmasGiftPrize?
    }

    let staticState: StaticState
    let hasAnimatingContent: Bool
    let christmasMotionActive: Bool
    let giftWobblePhase: CGFloat
    let giftConfettiCount: Int
    let giftBannerTimer: CGFloat
    let keepsakeBounceTimer: CGFloat

    static func hasOverlayContent(duoEngine: DuoEngine, settings: CatSettings, status: InputEngineStatus) -> Bool {
        let left = duoEngine.leftPhysics
        let right = duoEngine.rightPhysics
        let isDuo = settings.duoMode
        let hasOverriddenPaws = isDuo && (
            left.duoPawOverride.left != nil || left.duoPawOverride.right != nil
            || right.duoPawOverride.left != nil || right.duoPawOverride.right != nil
        )
        let hasKeycaps = !left.floatingKeycaps.isEmpty || (isDuo && !right.floatingKeycaps.isEmpty)
        let hasChristmasOverlay = ChristmasStageController.shared.hasVisibleOverlay(isDeeplySettled: duoEngine.isDeeplySettled)
        return hasOverriddenPaws
            || !duoEngine.duoSparks.isEmpty
            || hasKeycaps
            || hasChristmasOverlay
            || settings.isEditMode
            || status.needsAttention
    }

    init(
        duoEngine: DuoEngine,
        settings: CatSettings,
        status: InputEngineStatus,
        size: CGSize,
        pixelSize: (Int, Int),
        colorSpaceName: CFString?
    ) {
        let left = duoEngine.leftPhysics
        let right = duoEngine.rightPhysics
        let isDuo = settings.duoMode
        let stage = ChristmasStageController.shared
        let xmasActive = settings.effectiveChristmasActive
        let isSettled = duoEngine.isDeeplySettled
        let motionActive = xmasActive && !isSettled && stage.hasActiveMotion
        staticState = StaticState(
            duoMode: isDuo,
            duoSpacing: settings.duoSpacing,
            flipped: settings.flipHorizontal,
            coat: settings.coatTheme,
            partnerCoat: settings.partnerCoatTheme,
            size: size,
            scale: settings.scale,
            pixelW: pixelSize.0,
            pixelH: pixelSize.1,
            colorSpaceName: colorSpaceName,
            isEditMode: settings.isEditMode,
            language: settings.language,
            showPermissionPill: status.needsAttention,
            permissionPillText: status.permissionPillText,
            christmasActive: xmasActive,
            christmasSnow: settings.christmasSnow,
            giftPhase: xmasActive ? stage.giftPhase : .hidden,
            activeGiftPrize: xmasActive ? stage.activeGiftPrize : nil
        )
        let hasOverriddenPaws = isDuo && (
            left.duoPawOverride.left != nil || left.duoPawOverride.right != nil
            || right.duoPawOverride.left != nil || right.duoPawOverride.right != nil
        )
        let hasKeycaps = !left.floatingKeycaps.isEmpty || (isDuo && !right.floatingKeycaps.isEmpty)
        hasAnimatingContent = hasOverriddenPaws || !duoEngine.duoSparks.isEmpty || hasKeycaps || motionActive
        christmasMotionActive = motionActive
        if motionActive {
            giftWobblePhase = stage.giftWobblePhase
            giftConfettiCount = stage.giftConfetti.count
            giftBannerTimer = stage.giftBannerTimer
            keepsakeBounceTimer = stage.keepsakeBounceTimer
        } else {
            giftWobblePhase = 0
            giftConfettiCount = 0
            giftBannerTimer = 0
            keepsakeBounceTimer = 0
        }
    }

    func visiblyDiffers(from previous: OverlayPose) -> Bool {
        if staticState != previous.staticState { return true }
        if hasAnimatingContent || previous.hasAnimatingContent { return true }
        if christmasMotionActive || previous.christmasMotionActive {
            if abs(giftWobblePhase - previous.giftWobblePhase) >= 0.005 { return true }
            if giftConfettiCount != previous.giftConfettiCount { return true }
            if abs(giftBannerTimer - previous.giftBannerTimer) >= 0.01 { return true }
            if abs(keepsakeBounceTimer - previous.keepsakeBounceTimer) >= 0.005 { return true }
        }
        return false
    }
}

final class CatCanvasView: NSView {
    let duoEngine = DuoEngine()
    var physics: CatPhysics { duoEngine.leftPhysics }
    var onRequestPermission: (() -> Void)?
    var onRightClickMenu: ((NSEvent) -> Void)?
    var onWakeActive: (() -> Void)?
    var onChristmasGiftChanged: (() -> Void)?

    private var lastHoverCanvasPt: CGPoint?
    private var lastHoverWasPartner = false
    private var lastBodyHoverPt: CGPoint?
    private var lastBodyHoverWasPartner = false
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

    // 4 dirty-tracked hardware-composited sublayers (back-to-front)
    private let deskLayer = CatCanvasView.makeSublayer()
    private let leftBuddyLayer = CatCanvasView.makeSublayer()
    private let rightBuddyLayer = CatCanvasView.makeSublayer(initiallyHidden: true)
    private let overlayLayer = CatCanvasView.makeSublayer(initiallyHidden: true)

    // Independent double-buffered BGRA8888 bitmap pools per sublayer
    private let deskBitmapPool = SublayerBitmapPool()
    private let leftBuddyBitmapPool = SublayerBitmapPool()
    private let rightBuddyBitmapPool = SublayerBitmapPool()
    private let overlayBitmapPool = SublayerBitmapPool()

    private var lastDeskPose: DeskPose?
    private var lastLeftBuddyPose: BuddyPose?
    private var lastRightBuddyPose: BuddyPose?
    private var lastOverlayPose: OverlayPose?

    private static let fallbackColorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
    private static let disabledLayerActions: [String: CAAction] = [
        "contents": NSNull(),
        "bounds": NSNull(),
        "position": NSNull(),
        "hidden": NSNull(),
        "contentsScale": NSNull(),
        "sublayers": NSNull(),
        "onOrderIn": NSNull(),
        "onOrderOut": NSNull()
    ]

    private static func makeSublayer(initiallyHidden: Bool = false) -> CALayer {
        let sub = CALayer()
        sub.isOpaque = false
        sub.backgroundColor = CGColor.clear
        sub.isHidden = initiallyHidden
        sub.actions = disabledLayerActions
        return sub
    }

    private static func buddyCanvasSubRect(
        isDuo: Bool,
        spacing: CGFloat,
        isRightBuddy: Bool,
        flipped: Bool
    ) -> CGRect {
        guard isDuo else {
            return CGRect(origin: .zero, size: CatPhysics.soloCanvasSize)
        }
        let canvasWidth: CGFloat = 368.0 + spacing
        let h: CGFloat = 320.0
        let subW: CGFloat = 310.0
        let unflippedX: CGFloat = isRightBuddy ? (canvasWidth - subW) : 0.0 // [0, 0, 310, 320] left; [canvasWidth - 310, 0, 310, 320] right
        let x = flipped ? (canvasWidth - unflippedX - subW) : unflippedX
        return CGRect(x: x, y: 0, width: subW, height: h)
    }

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
        let settings = CatSettings.shared
        duoEngine.leftPhysics.assignedHat = settings.hat
        duoEngine.leftPhysics.assignedAccessory = settings.accessory
        duoEngine.rightPhysics.assignedHat = settings.partnerHat
        duoEngine.rightPhysics.assignedAccessory = settings.partnerAccessory
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        if let root = layer {
            ensureSublayersInstalled(in: root)
        }
    }

    private func ensureSublayersInstalled(in rootLayer: CALayer) {
        rootLayer.isOpaque = false
        rootLayer.backgroundColor = CGColor.clear
        rootLayer.actions = Self.disabledLayerActions
        if rootLayer.contents != nil {
            rootLayer.contents = nil
        }
        if deskLayer.superlayer !== rootLayer
            || leftBuddyLayer.superlayer !== rootLayer
            || rightBuddyLayer.superlayer !== rootLayer
            || overlayLayer.superlayer !== rootLayer {
            rootLayer.sublayers = [deskLayer, leftBuddyLayer, rightBuddyLayer, overlayLayer]
        }
    }

    func invalidateCachedLayerPoses() {
        lastDeskPose = nil
        lastLeftBuddyPose = nil
        lastRightBuddyPose = nil
        lastOverlayPose = nil
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let root = layer {
            ensureSublayersInstalled(in: root)
            if let backingScale = window?.backingScaleFactor {
                root.contentsScale = backingScale
            }
        }
        invalidateCachedLayerPoses()
        needsDisplay = true
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        if let root = layer, let backingScale = window?.backingScaleFactor {
            root.contentsScale = backingScale
        }
        invalidateCachedLayerPoses()
        needsDisplay = true
    }

    private func currentRenderContextMetrics() -> (backingScale: CGFloat, fullPW: Int, fullPH: Int, colorSpace: CGColorSpace, csName: CFString?) {
        let backingScale = window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2.0
        let fullPW = max(1, Int(round(bounds.width * backingScale)))
        let fullPH = max(1, Int(round(bounds.height * backingScale)))
        let colorSpace = window?.colorSpace?.cgColorSpace
            ?? NSScreen.main?.colorSpace?.cgColorSpace
            ?? Self.fallbackColorSpace
        return (backingScale, fullPW, fullPH, colorSpace, colorSpace.name)
    }

    override func updateLayer() {
        guard let rootLayer = self.layer else { return }
        let settings = CatSettings.shared
        let isDuo = settings.duoMode
        let duoSpacing = settings.duoSpacing
        let spacing = duoSpacing.points
        let canvasWidth = isDuo ? (368.0 + spacing) : CatPhysics.soloCanvasSize.width
        let canvasSize = isDuo ? CGSize(width: canvasWidth, height: 320.0) : CatPhysics.soloCanvasSize
        guard canvasSize.width > 0, canvasSize.height > 0, bounds.width > 0, bounds.height > 0 else { return }

        let metrics = currentRenderContextMetrics()
        let backingScale = metrics.backingScale
        let fullPW = metrics.fullPW
        let fullPH = metrics.fullPH
        let colorSpace = metrics.colorSpace
        let csName = metrics.csName

        let status = InputEngine.shared.status
        let flipped = settings.flipHorizontal
        let viewSize = bounds.size
        let leftPhysics = duoEngine.leftPhysics
        let rightPhysics = duoEngine.rightPhysics
        if leftPhysics.assignedHat != settings.hat {
            leftPhysics.assignedHat = settings.hat
        }
        if leftPhysics.assignedAccessory != settings.accessory {
            leftPhysics.assignedAccessory = settings.accessory
        }
        if rightPhysics.assignedHat != settings.partnerHat {
            rightPhysics.assignedHat = settings.partnerHat
        }
        if rightPhysics.assignedAccessory != settings.partnerAccessory {
            rightPhysics.assignedAccessory = settings.partnerAccessory
        }
        let leftDuoX: CGFloat = 4.0
        let rightDuoX: CGFloat = 4.0 + spacing

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        ensureSublayersInstalled(in: rootLayer)
        if rootLayer.contentsScale != backingScale {
            rootLayer.contentsScale = backingScale
        }

        let fullCanvasRect = CGRect(origin: .zero, size: canvasSize)
        let fullGeo = SublayerSliceGeometry.compute(
            subRect: fullCanvasRect,
            canvasSize: canvasSize,
            fullPW: fullPW,
            fullPH: fullPH,
            backingScale: backingScale
        )

        // 1. Desk Sublayer (Mouse + Keyboard) — 0 redraws/sec during idle, music vibing, solo play, or duo snuggle!
        if deskLayer.contentsScale != backingScale { deskLayer.contentsScale = backingScale }
        if deskLayer.frame != fullGeo.frame { deskLayer.frame = fullGeo.frame }
        let deskPose = DeskPose(
            physics: leftPhysics,
            settings: settings,
            size: viewSize,
            pixelSize: (fullGeo.pixelWidth, fullGeo.pixelHeight),
            colorSpaceName: csName
        )
        if lastDeskPose == nil || deskPose.visiblyDiffers(from: lastDeskPose!) || deskLayer.contents == nil {
            deskLayer.contents = deskBitmapPool.drawImage(geometry: fullGeo, colorSpace: colorSpace) { ctx in
                CatRenderer.drawDeskLayer(
                    in: ctx,
                    physics: leftPhysics,
                    isDuo: isDuo,
                    flipped: flipped
                )
            }
            lastDeskPose = deskPose
        }

        // 2. Left Buddy Sublayer — tight sub-rect in Duo Mode, only redraws when leftPhysics pose changes!
        let leftSubRect = Self.buddyCanvasSubRect(isDuo: isDuo, spacing: spacing, isRightBuddy: false, flipped: flipped)
        let leftGeo = SublayerSliceGeometry.compute(
            subRect: leftSubRect,
            canvasSize: canvasSize,
            fullPW: fullPW,
            fullPH: fullPH,
            backingScale: backingScale
        )
        if leftBuddyLayer.contentsScale != backingScale { leftBuddyLayer.contentsScale = backingScale }
        if leftBuddyLayer.frame != leftGeo.frame { leftBuddyLayer.frame = leftGeo.frame }
        let leftPose = BuddyPose(
            physics: leftPhysics,
            coat: settings.coatTheme,
            eyeTheme: settings.eyeTheme,
            hat: settings.hat,
            accessory: settings.accessory,
            duoMode: isDuo,
            duoSpacing: duoSpacing,
            isRightBuddy: false,
            flipped: flipped,
            christmasActive: settings.effectiveChristmasActive,
            christmasInteractions: settings.christmasInteractions,
            size: viewSize,
            pixelSize: (leftGeo.pixelWidth, leftGeo.pixelHeight),
            colorSpaceName: csName
        )
        if lastLeftBuddyPose == nil || leftPose.visiblyDiffers(from: lastLeftBuddyPose!) || leftBuddyLayer.contents == nil {
            leftBuddyLayer.contents = leftBuddyBitmapPool.drawImage(geometry: leftGeo, colorSpace: colorSpace) { ctx in
                CatRenderer.drawBuddyLayer(
                    in: ctx,
                    physics: leftPhysics,
                    coat: settings.coatTheme,
                    eyeTheme: settings.eyeTheme,
                    xOffset: isDuo ? leftDuoX : 0.0,
                    canvasWidth: canvasWidth,
                    flipped: flipped,
                    skipOverriddenPaws: isDuo
                )
            }
            lastLeftBuddyPose = leftPose
        }

        // 3. Right Buddy Sublayer — hidden with nil contents in Solo Mode; independent dirty check in Duo Mode!
        if !isDuo {
            if !rightBuddyLayer.isHidden { rightBuddyLayer.isHidden = true }
            if rightBuddyLayer.contents != nil { rightBuddyLayer.contents = nil }
            lastRightBuddyPose = nil
            rightBuddyBitmapPool.releaseBuffers()
        } else {
            let rightSubRect = Self.buddyCanvasSubRect(isDuo: true, spacing: spacing, isRightBuddy: true, flipped: flipped)
            let rightGeo = SublayerSliceGeometry.compute(
                subRect: rightSubRect,
                canvasSize: canvasSize,
                fullPW: fullPW,
                fullPH: fullPH,
                backingScale: backingScale
            )
            if rightBuddyLayer.isHidden { rightBuddyLayer.isHidden = false }
            if rightBuddyLayer.contentsScale != backingScale { rightBuddyLayer.contentsScale = backingScale }
            if rightBuddyLayer.frame != rightGeo.frame { rightBuddyLayer.frame = rightGeo.frame }
            let rightPose = BuddyPose(
                physics: rightPhysics,
                coat: settings.partnerCoatTheme,
                eyeTheme: settings.partnerEyeTheme,
                hat: settings.partnerHat,
                accessory: settings.partnerAccessory,
                duoMode: true,
                duoSpacing: duoSpacing,
                isRightBuddy: true,
                flipped: flipped,
                christmasActive: settings.effectiveChristmasActive,
                christmasInteractions: settings.christmasInteractions,
                size: viewSize,
                pixelSize: (rightGeo.pixelWidth, rightGeo.pixelHeight),
                colorSpaceName: csName
            )
            if lastRightBuddyPose == nil || rightPose.visiblyDiffers(from: lastRightBuddyPose!) || rightBuddyLayer.contents == nil {
                rightBuddyLayer.contents = rightBuddyBitmapPool.drawImage(geometry: rightGeo, colorSpace: colorSpace) { ctx in
                    CatRenderer.drawBuddyLayer(
                        in: ctx,
                        physics: rightPhysics,
                        coat: settings.partnerCoatTheme,
                        eyeTheme: settings.partnerEyeTheme,
                        xOffset: rightDuoX,
                        canvasWidth: canvasWidth,
                        flipped: flipped,
                        skipOverriddenPaws: true
                    )
                }
                lastRightBuddyPose = rightPose
            }
        }

        // 4. Overlay Sublayer — hidden with nil contents & ZERO bitmap allocation 98% of the time!
        let hasOverlay = OverlayPose.hasOverlayContent(duoEngine: duoEngine, settings: settings, status: status)
        if !hasOverlay {
            if !overlayLayer.isHidden { overlayLayer.isHidden = true }
            if overlayLayer.contents != nil { overlayLayer.contents = nil }
            lastOverlayPose = nil
            overlayBitmapPool.releaseIfMismatched(
                pixelWidth: fullGeo.pixelWidth,
                pixelHeight: fullGeo.pixelHeight,
                colorSpaceName: csName
            )
        } else {
            if overlayLayer.isHidden { overlayLayer.isHidden = false }
            if overlayLayer.contentsScale != backingScale { overlayLayer.contentsScale = backingScale }
            if overlayLayer.frame != fullGeo.frame { overlayLayer.frame = fullGeo.frame }
            let overlayPose = OverlayPose(
                duoEngine: duoEngine,
                settings: settings,
                status: status,
                size: viewSize,
                pixelSize: (fullGeo.pixelWidth, fullGeo.pixelHeight),
                colorSpaceName: csName
            )
            if lastOverlayPose == nil || overlayPose.visiblyDiffers(from: lastOverlayPose!) || overlayLayer.contents == nil {
                overlayLayer.contents = overlayBitmapPool.drawImage(geometry: fullGeo, colorSpace: colorSpace) { ctx in
                    CatRenderer.drawOverlayLayer(
                        in: ctx,
                        leftPhysics: leftPhysics,
                        rightPhysics: isDuo ? rightPhysics : nil,
                        duoSparks: duoEngine.duoSparks,
                        showPermissionPill: status.needsAttention,
                        permissionPillText: status.permissionPillText
                    )
                }
                lastOverlayPose = overlayPose
            }
        }

        CATransaction.commit()
    }

    func poseNeedsDisplay() -> Bool {
        let settings = CatSettings.shared
        let isDuo = settings.duoMode
        let duoSpacing = settings.duoSpacing
        let spacing = duoSpacing.points
        let canvasWidth = isDuo ? (368.0 + spacing) : CatPhysics.soloCanvasSize.width
        let canvasSize = isDuo ? CGSize(width: canvasWidth, height: 320.0) : CatPhysics.soloCanvasSize
        guard canvasSize.width > 0, canvasSize.height > 0, bounds.width > 0, bounds.height > 0 else { return false }

        let metrics = currentRenderContextMetrics()
        let fullPW = metrics.fullPW
        let fullPH = metrics.fullPH
        let backingScale = metrics.backingScale
        let csName = metrics.csName

        let status = InputEngine.shared.status
        let flipped = settings.flipHorizontal
        let viewSize = bounds.size
        let leftPhysics = duoEngine.leftPhysics
        let rightPhysics = duoEngine.rightPhysics

        let fullGeo = SublayerSliceGeometry.compute(
            subRect: CGRect(origin: .zero, size: canvasSize),
            canvasSize: canvasSize,
            fullPW: fullPW,
            fullPH: fullPH,
            backingScale: backingScale
        )

        guard let prevDesk = lastDeskPose else { return true }
        let curDesk = DeskPose(
            physics: leftPhysics,
            settings: settings,
            size: viewSize,
            pixelSize: (fullGeo.pixelWidth, fullGeo.pixelHeight),
            colorSpaceName: csName
        )
        if curDesk.visiblyDiffers(from: prevDesk) { return true }

        let leftGeo = SublayerSliceGeometry.compute(
            subRect: Self.buddyCanvasSubRect(isDuo: isDuo, spacing: spacing, isRightBuddy: false, flipped: flipped),
            canvasSize: canvasSize,
            fullPW: fullPW,
            fullPH: fullPH,
            backingScale: backingScale
        )
        guard let prevLeft = lastLeftBuddyPose else { return true }
        let curLeft = BuddyPose(
            physics: leftPhysics,
            coat: settings.coatTheme,
            eyeTheme: settings.eyeTheme,
            hat: settings.hat,
            accessory: settings.accessory,
            duoMode: isDuo,
            duoSpacing: duoSpacing,
            isRightBuddy: false,
            flipped: flipped,
            christmasActive: settings.effectiveChristmasActive,
            christmasInteractions: settings.christmasInteractions,
            size: viewSize,
            pixelSize: (leftGeo.pixelWidth, leftGeo.pixelHeight),
            colorSpaceName: csName
        )
        if curLeft.visiblyDiffers(from: prevLeft) { return true }

        if isDuo {
            if rightBuddyLayer.isHidden { return true }
            let rightGeo = SublayerSliceGeometry.compute(
                subRect: Self.buddyCanvasSubRect(isDuo: true, spacing: spacing, isRightBuddy: true, flipped: flipped),
                canvasSize: canvasSize,
                fullPW: fullPW,
                fullPH: fullPH,
                backingScale: backingScale
            )
            guard let prevRight = lastRightBuddyPose else { return true }
            let curRight = BuddyPose(
                physics: rightPhysics,
                coat: settings.partnerCoatTheme,
                eyeTheme: settings.partnerEyeTheme,
                hat: settings.partnerHat,
                accessory: settings.partnerAccessory,
                duoMode: true,
                duoSpacing: duoSpacing,
                isRightBuddy: true,
                flipped: flipped,
                christmasActive: settings.effectiveChristmasActive,
                christmasInteractions: settings.christmasInteractions,
                size: viewSize,
                pixelSize: (rightGeo.pixelWidth, rightGeo.pixelHeight),
                colorSpaceName: csName
            )
            if curRight.visiblyDiffers(from: prevRight) { return true }
        } else if !rightBuddyLayer.isHidden {
            return true
        }

        let hasOverlay = OverlayPose.hasOverlayContent(duoEngine: duoEngine, settings: settings, status: status)
        if hasOverlay {
            if overlayLayer.isHidden { return true }
            guard let prevOverlay = lastOverlayPose else { return true }
            let curOverlay = OverlayPose(
                duoEngine: duoEngine,
                settings: settings,
                status: status,
                size: viewSize,
                pixelSize: (fullGeo.pixelWidth, fullGeo.pixelHeight),
                colorSpaceName: csName
            )
            if curOverlay.visiblyDiffers(from: prevOverlay) { return true }
        } else if !overlayLayer.isHidden {
            return true
        }

        return false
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

    func dismissEditBoxIfNeeded() {
        guard CatSettings.shared.isEditMode, !isDraggingOrResizing else { return }
        CatSettings.shared.isEditMode = false
        needsDisplay = true
        updateHoverAndClickThrough()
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
            lastBodyHoverWasPartner = false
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
            lastBodyHoverWasPartner = false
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
        let leftDuoX: CGFloat = 4.0
        let rightDuoX: CGFloat = 4.0 + settings.duoSpacing.points
        if settings.duoMode {
            duoEngine.leftPhysics.updateTailHover(canvasPoint: CGPoint(x: catPt.x - leftDuoX, y: catPt.y))
            duoEngine.rightPhysics.updateTailHover(canvasPoint: CGPoint(x: catPt.x - rightDuoX, y: catPt.y))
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
                        localPt = CGPoint(x: catPt.x - (isPartner ? rightDuoX : leftDuoX), y: catPt.y)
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
            if lastBodyHoverWasPartner != isPartner {
                lastBodyHoverPt = nil
                bodyStrokeAccumulator = 0
            }
            if let prev = lastBodyHoverPt {
                let delta = hypot(catPt.x - prev.x, catPt.y - prev.y)
                if delta > 1.2 && delta < 80 {
                    bodyStrokeAccumulator += delta
                    let now = CACurrentMediaTime()
                    if bodyStrokeAccumulator >= 55.0 && (now - lastBodyInteractTime) >= 3.5 {
                        bodyStrokeAccumulator = 0
                        lastBodyInteractTime = now
                        if settings.duoMode {
                            duoEngine.triggerInteraction(preferPartner: isPartner)
                        } else {
                            physics.triggerSoloPlayInteraction()
                        }
                        onWakeActive?()
                        needsDisplay = true
                    }
                }
            }
            lastBodyHoverPt = catPt
            lastBodyHoverWasPartner = isPartner
        } else {
            lastBodyHoverPt = nil
            lastBodyHoverWasPartner = false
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
            if zone == .christmasGift || zone == .permissionPill {
                setCustomCursor(.pointingHand)
            } else if zone == .head || (zone == .body && !locked) {
                setCustomCursor(.openHand)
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
                    dismissEditBoxIfNeeded()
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
            let hit = CatRenderer.hitTestDuo(
                point: catPt,
                leftPhysics: duoEngine.leftPhysics,
                rightPhysics: duoEngine.rightPhysics,
                showPermissionPill: showPill
            )
            let zone = hit.zone
            if zone == .permissionPill {
                onRequestPermission?()
                return
            }
            if zone == .christmasGift {
                handleChristmasGiftClick()
                return
            }

            // Double-clicking the buddy triggers a playful interaction (Duo interaction or Solo playful hop/wave)!
            if event.clickCount == 2 && !settings.isEditMode && (zone == .head || zone == .body) {
                if settings.duoMode {
                    duoEngine.triggerInteraction(preferPartner: hit.isPartner)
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

    private func handleChristmasGiftClick() {
        let settings = CatSettings.shared
        let outcome = ChristmasStageController.shared.handleGiftOrKeepsakeClick(settings: settings)
        switch outcome {
        case .none:
            return
        case .pounced:
            duoEngine.leftPhysics.wakeGently()
            if settings.duoMode {
                duoEngine.rightPhysics.wakeGently()
                duoEngine.triggerGiftPounce(unwrapped: false, prize: nil)
            } else {
                physics.triggerGiftPounce(unwrapped: false, prize: nil)
            }
            KeySoundEngine.shared.playHolidayChime(.bellTap)
        case .unwrapped(let prize, let isNew):
            duoEngine.leftPhysics.wakeGently()
            if settings.duoMode {
                duoEngine.rightPhysics.wakeGently()
                duoEngine.triggerGiftPounce(unwrapped: true, prize: prize)
            } else {
                physics.triggerGiftPounce(unwrapped: true, prize: prize)
            }
            KeySoundEngine.shared.playHolidayChime(
                prize.isSecretRare ? .treeStar : .giftUnwrap,
                volume: isNew ? 0.80 : 0.72
            )
            onChristmasGiftChanged?()
        case .keepsakeTapped(let prize):
            duoEngine.leftPhysics.wakeGently()
            if settings.duoMode {
                duoEngine.rightPhysics.wakeGently()
                duoEngine.triggerGiftPounce(unwrapped: false, prize: prize)
            } else {
                physics.triggerGiftPounce(unwrapped: false, prize: prize)
            }
            KeySoundEngine.shared.playHolidayChime(.bellTap, volume: 0.56)
        }
        invalidateCachedLayerPoses()
        needsDisplay = true
        onWakeActive?()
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

    /// Spawns a persistent interactive 3D Christmas blind box on the desk, wakes the
    /// companion(s) from deep sleep if needed, plays a festive chime, and forces a render.
    func spawnInteractiveChristmasGift() {
        let settings = CatSettings.shared
        catView.duoEngine.leftPhysics.wakeGently()
        if settings.duoMode {
            catView.duoEngine.rightPhysics.wakeGently()
        }
        ChristmasStageController.shared.spawnInteractiveGift(settings: settings)
        KeySoundEngine.shared.playHolidayChime(.giftUnwrap)
        catView.invalidateCachedLayerPoses()
        catView.needsDisplay = true
        catView.updateHoverAndClickThrough()
        catView.onWakeActive?()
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
