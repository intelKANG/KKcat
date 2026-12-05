import Foundation
import CoreGraphics
import QuartzCore

// MARK: - Duo Social Interaction Types

enum DuoInteractionKind: Equatable {
    case none
    case snuggle
    case playFight
    case boopPlay
    case snowballToss
}

struct DuoSpark: Equatable {
    var position: CGPoint
    var velocity: CGPoint
    var age: CGFloat
    let lifetime: CGFloat
    let isHeart: Bool
    let isImpact: Bool
}

// MARK: - Duo Engine (Co-Typing & Buddy Social Interaction Coordinator)

final class DuoEngine {
    let leftPhysics: CatPhysics
    let rightPhysics: CatPhysics

    private(set) var interactionKind: DuoInteractionKind = .none
    private(set) var interactionProgress: CGFloat = 0
    private(set) var duoSparks: [DuoSpark] = []

    var isInteractionActive: Bool {
        interactionKind != .none || !duoSparks.isEmpty
    }

    var isAnySoloPlaying: Bool {
        leftPhysics.isSoloPlaying || (CatSettings.shared.duoMode && rightPhysics.isSoloPlaying)
    }

    var isMusicVibing: Bool {
        let leftVibing = leftPhysics.musicHeadphoneIntensity.value > 0.02 || !leftPhysics.musicNotes.isEmpty
        if CatSettings.shared.duoMode {
            let rightVibing = rightPhysics.musicHeadphoneIntensity.value > 0.02 || !rightPhysics.musicNotes.isEmpty
            return leftVibing || rightVibing
        }
        return leftVibing
    }

    var isDeeplySettled: Bool {
        if CatSettings.shared.duoMode {
            return leftPhysics.isDeeplySettled && rightPhysics.isDeeplySettled && !isInteractionActive
        }
        return leftPhysics.isDeeplySettled
    }

    // Internal interaction choreography state
    private var interactionElapsed: CGFloat = 0
    private var interactionDuration: CGFloat = 0
    private var instigatorIsLeft: Bool = true
    private var lastInteractionKind: DuoInteractionKind = .none
    private var lastObservedFrequency: DuoActivityFrequency
    private var nextAutoInteractionTimer: CGFloat
    private var sparkCooldown: CGFloat = 0
    private var boopHeartSpawned: Bool = false
    private var boopTwitchCount: Int = 0
    private var snowballFirstLaunched: Bool = false
    private var snowballReturnLaunched: Bool = false
    private var snowballFirstImpactReacted: Bool = false
    private var snowballReturnImpactReacted: Bool = false

    // Spacebar alternation & burst tracking
    private var spaceTurnIsLeft: Bool = true
    private var lastSpaceTime: CFTimeInterval = 0
    private var lastKeyDownTime: CFTimeInterval = 0
    private var rapidKeyBurstCount: Int = 0

    // Independent per-buddy activity timestamps (decoupled sleep & Partner Glance)
    private(set) var leftLastActiveTime: CFTimeInterval
    private(set) var rightLastActiveTime: CFTimeInterval
    private var leftLastKeyTime: CFTimeInterval = 0
    private var rightLastKeyTime: CFTimeInterval = 0

    private static func randomCooldown(for frequency: DuoActivityFrequency) -> CGFloat {
        switch frequency {
        case .quiet:  return CGFloat.random(in: 95.0...150.0)
        case .normal: return CGFloat.random(in: 35.0...60.0)
        case .lively: return CGFloat.random(in: 14.0...26.0)
        }
    }

    init() {
        let now = CACurrentMediaTime()
        self.leftLastActiveTime = now
        self.rightLastActiveTime = now

        let freq = CatSettings.shared.duoFrequency
        self.lastObservedFrequency = freq
        self.nextAutoInteractionTimer = Self.randomCooldown(for: freq)

        let settings = CatSettings.shared
        let left = CatPhysics()
        left.duoRole = settings.duoMode ? .left : .solo
        left.soloSideSign = settings.duoMode ? -1.0 : 0.0
        left.phaseOffset = 0
        left.applySettingsCoat(settings.coatTheme)
        left.applySettingsHat(settings.hat)
        left.applySettingsAccessory(settings.accessory)
        left.setAutonomousSoloPlayCooldown(CGFloat.random(in: 45.0...62.0))
        self.leftPhysics = left

        let right = CatPhysics()
        right.duoRole = .right
        right.soloSideSign = 1.0
        right.phaseOffset = 1.9
        right.applySettingsCoat(settings.partnerCoatTheme)
        right.applySettingsHat(settings.partnerHat)
        right.applySettingsAccessory(settings.partnerAccessory)
        right.setAutonomousSoloPlayCooldown(CGFloat.random(in: 68.0...85.0))
        self.rightPhysics = right
    }

    private func syncDuoSpacingOffsets(spacing S: CGFloat) {
        let kbOffsetX: CGFloat = 4.0 + 0.5 * S
        let leftX: CGFloat = 4.0
        let rightX: CGFloat = 4.0 + S

        leftPhysics.duoKeyOffsetX = kbOffsetX - leftX   // +0.5 * S
        rightPhysics.duoKeyOffsetX = kbOffsetX - rightX // -0.5 * S
        leftPhysics.duoWorldOffsetX = leftX
        rightPhysics.duoWorldOffsetX = rightX
    }

    // MARK: - Input Routing

    func routeKeyDown(_ key: PhysicalKey, at timestamp: CFTimeInterval? = nil) {
        let now = timestamp ?? CACurrentMediaTime()
        let settings = CatSettings.shared
        ChristmasStageController.shared.recordKeyPress()

        guard settings.duoMode else {
            leftPhysics.duoRole = .solo
            leftPhysics.soloSideSign = 0
            leftPhysics.duoKeyOffsetX = nil
            leftPhysics.duoWorldOffsetX = nil
            leftLastActiveTime = now
            leftLastKeyTime = now
            leftPhysics.triggerKeyDown(key, at: now)
            return
        }

        leftPhysics.duoRole = .left
        rightPhysics.duoRole = .right
        leftPhysics.soloSideSign = -1.0
        rightPhysics.soloSideSign = 1.0
        syncDuoSpacingOffsets(spacing: settings.duoSpacing.points)

        // Track typing bursts to gracefully interrupt playFight / boopPlay when user starts typing hard
        if now - lastKeyDownTime < 0.28 {
            rapidKeyBurstCount += 1
        } else {
            rapidKeyBurstCount = 1
        }
        lastKeyDownTime = now

        if (interactionKind == .playFight || interactionKind == .boopPlay || interactionKind == .snowballToss),
           (rapidKeyBurstCount >= 3 || InputEngine.shared.currentKPM >= 120 || InputEngine.shared.activeKeys.count >= 2) {
            cancelActiveInteraction()
        }

        let vk = key.visualKey
        if vk == .space {
            let isRapidBurst = (now - lastSpaceTime) < 0.22
            lastSpaceTime = now
            if isRapidBurst {
                // Rapid spacebar burst: both buddies smash space together!
                leftPhysics.duoAssignedSpace = true
                rightPhysics.duoAssignedSpace = true
                leftLastActiveTime = now
                rightLastActiveTime = now
                leftLastKeyTime = now
                rightLastKeyTime = now
                leftPhysics.triggerKeyDown(key, at: now, spawnBadge: true)
                rightPhysics.triggerKeyDown(key, at: now, spawnBadge: false)
            } else {
                spaceTurnIsLeft.toggle()
                if spaceTurnIsLeft {
                    leftPhysics.duoAssignedSpace = true
                    rightPhysics.duoAssignedSpace = false
                    leftLastActiveTime = now
                    leftLastKeyTime = now
                    leftPhysics.triggerKeyDown(key, at: now, spawnBadge: true)
                } else {
                    leftPhysics.duoAssignedSpace = false
                    rightPhysics.duoAssignedSpace = true
                    rightLastActiveTime = now
                    rightLastKeyTime = now
                    rightPhysics.triggerKeyDown(key, at: now, spawnBadge: false)
                    leftPhysics.recordExternalKeyGlowAndBadge(key, at: now)
                }
            }
            return
        }

        if key.prefersLeftPaw {
            leftLastActiveTime = now
            leftLastKeyTime = now
            leftPhysics.triggerKeyDown(key, at: now, spawnBadge: true)
        } else {
            rightLastActiveTime = now
            rightLastKeyTime = now
            rightPhysics.triggerKeyDown(key, at: now, spawnBadge: false)
            leftPhysics.recordExternalKeyGlowAndBadge(key, at: now)
        }
    }

    func routeMouseClick(button: Int, isDown: Bool) {
        if isDown {
            leftLastActiveTime = CACurrentMediaTime()
        }
        leftPhysics.triggerMouseClick(button: button, isDown: isDown)
    }

    func setDragging(_ dragging: Bool, dragDx: CGFloat = 0, dragDy: CGFloat = 0) {
        if dragging {
            let now = CACurrentMediaTime()
            leftLastActiveTime = now
            rightLastActiveTime = now
        }
        leftPhysics.setDragging(dragging, dragDx: dragDx, dragDy: dragDy)
        if CatSettings.shared.duoMode {
            rightPhysics.setDragging(dragging, dragDx: dragDx, dragDy: dragDy)
            if dragging && interactionKind != .none {
                cancelActiveInteraction()
            }
        }
    }

    // MARK: - Social Interactions

    /// Unified blind-box / desk keepsake paw pounce & joyful reaction for Solo & Duo modes.
    func triggerGiftPounce(unwrapped: Bool, prize: ChristmasGiftPrize? = nil) {
        let now = CACurrentMediaTime()
        let settings = CatSettings.shared
        leftLastActiveTime = now
        if !settings.duoMode {
            leftPhysics.triggerGiftPounce(unwrapped: unwrapped, prize: prize)
            return
        }

        if interactionKind != .none {
            cancelActiveInteraction()
        }
        rightLastActiveTime = now

        if unwrapped {
            leftPhysics.triggerGiftPounce(unwrapped: true, prize: prize)
            rightPhysics.triggerGiftPounce(unwrapped: true, prize: prize)
            if prize?.isSecretRare == true {
                let midX = 188.0 + 0.5 * settings.duoSpacing.points
                spawnHeart(at: CGPoint(x: midX - 10.0, y: 112.0))
                spawnHeart(at: CGPoint(x: midX + 10.0, y: 104.0))
            }
        } else {
            // Right cat sits right beside the right-front blind box and swats it playfully;
            // left cat perks its ears and glances curiously toward the box!
            rightPhysics.triggerGiftPounce(unwrapped: false, prize: prize)
            leftPhysics.triggerGiftGlance(excited: prize != nil)
        }
    }

    /// Unified double-click playful interaction: triggers a duo social interaction in Duo Mode,
    /// or a joyful solo play bounce/wave in Solo Mode.
    func triggerInteractivePlay() {
        let settings = CatSettings.shared
        if settings.duoMode {
            triggerRandomInteraction()
        } else {
            leftLastActiveTime = CACurrentMediaTime()
            leftPhysics.applySettingsCoat(settings.coatTheme)
            leftPhysics.applySettingsHat(settings.hat)
            leftPhysics.applySettingsAccessory(settings.accessory)
            leftPhysics.triggerSoloPlayInteraction()
        }
    }

    func triggerRandomInteraction() {
        triggerInteraction(preferPartner: nil)
    }

    func triggerInteraction(preferPartner: Bool? = nil) {
        let now = CACurrentMediaTime()
        let settings = CatSettings.shared
        leftPhysics.applySettingsCoat(settings.coatTheme)
        rightPhysics.applySettingsCoat(settings.partnerCoatTheme)
        leftPhysics.applySettingsHat(settings.hat)
        rightPhysics.applySettingsHat(settings.partnerHat)
        leftPhysics.applySettingsAccessory(settings.accessory)
        rightPhysics.applySettingsAccessory(settings.partnerAccessory)

        guard settings.duoMode else {
            leftPhysics.duoRole = .solo
            leftPhysics.soloSideSign = 0
            leftLastActiveTime = now
            leftPhysics.triggerSoloPlayInteraction()
            return
        }

        if preferPartner == true {
            rightLastActiveTime = now
        } else if preferPartner == false {
            leftLastActiveTime = now
        }

        if interactionKind == .none, let isPartnerTarget = preferPartner {
            let targetCat = isPartnerTarget ? rightPhysics : leftPhysics
            let otherCat = isPartnerTarget ? leftPhysics : rightPhysics

            // Never interrupt a sleeping partner or overlap an already solo-playing partner!
            if otherCat.sleepiness >= 0.45 && !otherCat.isSoloPlaying {
                targetCat.triggerSoloPlayInteraction()
                return
            }

            if !otherCat.isSoloPlaying && otherCat.bellyUpBlend <= 0.01 {
                let soloChance: Double = (targetCat.assignedCoat == .silverShaded) ? 0.65 : 0.50
                let forceMilkeeIntro = (targetCat.assignedCoat == .silverShaded && targetCat.milkeeExclusiveIntroRemaining > 0)
                if forceMilkeeIntro || Double.random(in: 0..<1) < soloChance {
                    targetCat.triggerSoloPlayInteraction()
                    return
                }
            }
        }

        triggerDuoSocialInteraction(automatic: false)
    }

    private func triggerDuoSocialInteraction(automatic: Bool) {
        let settings = CatSettings.shared
        guard settings.duoMode else { return }

        let freq = settings.duoFrequency
        var allKinds: [DuoInteractionKind]
        if freq == .quiet {
            // Keep quiet coding peaceful: prefer .snuggle / .boopPlay over .playFight
            if automatic || Double.random(in: 0..<1) < 0.80 {
                allKinds = [.snuggle, .boopPlay]
            } else {
                allKinds = [.snuggle, .boopPlay, .playFight]
            }
        } else {
            allKinds = [.snuggle, .playFight, .boopPlay]
        }
        if settings.effectiveChristmasActive && settings.christmasInteractions {
            allKinds.append(.snowballToss)
        }
        let candidates = allKinds.filter { $0 != lastInteractionKind }
        let chosen = candidates.randomElement() ?? .snuggle
        startInteraction(chosen)
    }

    private func startInteraction(_ kind: DuoInteractionKind) {
        if leftPhysics.isSoloPlaying {
            leftPhysics.cancelSoloPlay()
        }
        if rightPhysics.isSoloPlaying {
            rightPhysics.cancelSoloPlay()
        }
        let now = CACurrentMediaTime()
        leftLastActiveTime = now
        rightLastActiveTime = now

        interactionKind = kind
        lastInteractionKind = kind
        interactionElapsed = 0
        interactionProgress = 0
        sparkCooldown = 0
        boopHeartSpawned = false
        boopTwitchCount = 0
        snowballFirstLaunched = false
        snowballReturnLaunched = false
        snowballFirstImpactReacted = false
        snowballReturnImpactReacted = false
        instigatorIsLeft = Bool.random()
        let freq = CatSettings.shared.duoFrequency
        lastObservedFrequency = freq
        nextAutoInteractionTimer = Self.randomCooldown(for: freq)

        switch kind {
        case .snuggle:      interactionDuration = 3.8
        case .playFight:    interactionDuration = 4.2
        case .boopPlay:     interactionDuration = 3.2
        case .snowballToss: interactionDuration = 3.6
        case .none:         interactionDuration = 0
        }

        leftPhysics.wakeGently()
        rightPhysics.wakeGently()
    }

    private func cancelActiveInteraction() {
        interactionKind = .none
        interactionElapsed = 0
        interactionProgress = 0
        interactionDuration = 0
        snowballFirstLaunched = false
        snowballReturnLaunched = false
        snowballFirstImpactReacted = false
        snowballReturnImpactReacted = false
        clearDuoOverrides(on: leftPhysics)
        clearDuoOverrides(on: rightPhysics)
    }

    private func clearDuoOverrides(on physics: CatPhysics) {
        physics.duoPawOverride = (nil, nil)
        physics.duoBodyShiftOffset = 0
        physics.duoHeadYawOverride = nil
        physics.duoHeadPitchOverride = nil
        physics.duoHeadTiltOverride = nil
        physics.duoEarFoldBoost = 0
        physics.duoAngerBoost = 0
        physics.duoHuntBoost = 0
        physics.duoSnuggleSquint = 0
        physics.duoSuppressPointerRest = false
    }

    // MARK: - Simulation Step

    func step(dt rawDt: CGFloat, windowFrameInScreen: CGRect) {
        let dt = min(rawDt, 1.0 / 25.0)
        let settings = CatSettings.shared

        guard settings.duoMode else {
            if interactionKind != .none {
                cancelActiveInteraction()
            }
            if !duoSparks.isEmpty {
                duoSparks.removeAll()
            }
            leftPhysics.duoRole = .solo
            leftPhysics.soloSideSign = 0
            leftPhysics.roleIdleOverrideSeconds = nil
            leftPhysics.allowAutonomousSoloPlay = true
            leftPhysics.duoKeyOffsetX = nil
            leftPhysics.duoWorldOffsetX = nil
            leftPhysics.applySettingsCoat(settings.coatTheme)
            leftPhysics.applySettingsHat(settings.hat)
            leftPhysics.applySettingsAccessory(settings.accessory)
            leftPhysics.isDuoInteractionActive = false
            clearDuoOverrides(on: leftPhysics)
            leftPhysics.step(dt: dt, windowFrameInScreen: windowFrameInScreen, pollGlobalMouse: true)
            stepChristmasStage(dt: dt, windowFrameInScreen: windowFrameInScreen)
            return
        }

        let S = settings.duoSpacing.points
        leftPhysics.duoRole = .left
        rightPhysics.duoRole = .right
        leftPhysics.soloSideSign = -1.0
        rightPhysics.soloSideSign = 1.0
        syncDuoSpacingOffsets(spacing: S)
        leftPhysics.applySettingsCoat(settings.coatTheme)
        rightPhysics.applySettingsCoat(settings.partnerCoatTheme)
        leftPhysics.applySettingsHat(settings.hat)
        rightPhysics.applySettingsHat(settings.partnerHat)
        leftPhysics.applySettingsAccessory(settings.accessory)
        rightPhysics.applySettingsAccessory(settings.partnerAccessory)

        let currentFreq = settings.duoFrequency
        if currentFreq != lastObservedFrequency {
            lastObservedFrequency = currentFreq
            nextAutoInteractionTimer = Self.randomCooldown(for: currentFreq)
        }

        let engine = InputEngine.shared
        let now = CACurrentMediaTime()

        // Clear space assignment once space is released
        if !engine.activeKeys.contains(.space) {
            leftPhysics.duoAssignedSpace = false
            rightPhysics.duoAssignedSpace = false
        }

        // Update decoupled per-buddy activity & idle overrides
        leftLastActiveTime = max(leftLastActiveTime, max(engine.lastMouseMoveTime, leftPhysics.lastLocalInteractTime))
        rightLastActiveTime = max(rightLastActiveTime, rightPhysics.lastLocalInteractTime)
        let leftIdleSeconds = CGFloat(max(0, now - leftLastActiveTime))
        let rightIdleSeconds = CGFloat(max(0, now - rightLastActiveTime))
        leftPhysics.roleIdleOverrideSeconds = leftIdleSeconds
        rightPhysics.roleIdleOverrideSeconds = rightIdleSeconds

        // Reset transient duo overrides each frame before applying active social state
        clearDuoOverrides(on: leftPhysics)
        clearDuoOverrides(on: rightPhysics)

        // Mutual exclusion: never start an automatic Duo interaction during solo play or belly-up!
        let soloBusy = isAnySoloPlaying || leftPhysics.bellyUpBlend > 0.01 || rightPhysics.bellyUpBlend > 0.01
        if interactionKind == .none {
            if soloBusy {
                if nextAutoInteractionTimer < 8.0 {
                    nextAutoInteractionTimer = CGFloat.random(in: 8.0...15.0)
                }
            } else if engine.activeKeys.isEmpty
                && min(leftIdleSeconds, rightIdleSeconds) > 3.0
                && leftPhysics.sleepiness < 0.45
                && rightPhysics.sleepiness < 0.45 {
                nextAutoInteractionTimer -= dt
                if nextAutoInteractionTimer <= 0 {
                    triggerDuoSocialInteraction(automatic: true)
                }
            }
        }

        // Advance active interaction, snuggleNap, or Partner Glance ("伙伴围观反应")
        let pointerActivelyMoving = (now - engine.lastMouseMoveTime < 0.35)
            || engine.leftMouseDown
            || engine.rightMouseDown
            || engine.middleMouseDown
        if interactionKind != .none {
            interactionElapsed += dt
            if interactionDuration > 0 {
                interactionProgress = min(1.0, interactionElapsed / interactionDuration)
            } else {
                interactionProgress = 1.0
            }

            if interactionElapsed >= interactionDuration {
                cancelActiveInteraction()
            } else {
                if !pointerActivelyMoving {
                    leftPhysics.duoSuppressPointerRest = true
                }
                applyActiveInteraction(dt: dt, spacing: S)
            }
        } else {
            // Snuggle nap: lean inward dynamically (`contactSpacing = 54`) while curled up sleepy together!
            let minSleep = min(leftPhysics.sleepiness, rightPhysics.sleepiness)
            if minSleep > 0.65 {
                let contactSpacing: CGFloat = 54.0
                let travel = max(0, (S - contactSpacing) * 0.5)
                let napBlend = min(1.0, (minSleep - 0.65) / 0.30)
                leftPhysics.duoBodyShiftOffset = travel * napBlend
                rightPhysics.duoBodyShiftOffset = -travel * napBlend
                if !pointerActivelyMoving {
                    leftPhysics.duoSuppressPointerRest = true
                }
            }

            // Partner Glance: idle awake partner gently turns head to watch its solo-playing buddy!
            let leftHasActiveKeys = engine.activeKeys.contains {
                $0.visualKey == .space ? leftPhysics.duoAssignedSpace : $0.prefersLeftPaw
            }
            let rightHasActiveKeys = engine.activeKeys.contains {
                $0.visualKey == .space ? rightPhysics.duoAssignedSpace : !$0.prefersLeftPaw
            }
            let leftTypingRecently = leftHasActiveKeys || (leftLastKeyTime > 0 && (now - leftLastKeyTime) < 1.5)
            let rightTypingRecently = rightHasActiveKeys || (rightLastKeyTime > 0 && (now - rightLastKeyTime) < 1.5)

            if leftPhysics.isSoloPlaying
                && rightPhysics.sleepiness < 0.5
                && !rightPhysics.isSoloPlaying
                && !rightTypingRecently {
                let glanceEnv = smoothEnvelope(leftPhysics.soloPlayProgress, fadeIn: 0.12, fadeOut: 0.16)
                rightPhysics.duoHeadYawOverride = -0.48 * glanceEnv
                rightPhysics.duoHeadPitchOverride = 0.12 * glanceEnv
            } else if rightPhysics.isSoloPlaying
                && leftPhysics.sleepiness < 0.5
                && !leftPhysics.isSoloPlaying
                && !leftTypingRecently {
                let glanceEnv = smoothEnvelope(rightPhysics.soloPlayProgress, fadeIn: 0.12, fadeOut: 0.16)
                leftPhysics.duoHeadYawOverride = 0.48 * glanceEnv
                leftPhysics.duoHeadPitchOverride = 0.12 * glanceEnv
            }
        }

        let duoActiveNow = (interactionKind != .none)
        let duoBusyNow = isInteractionActive
        leftPhysics.isDuoInteractionActive = duoActiveNow
        rightPhysics.isDuoInteractionActive = duoActiveNow
        leftPhysics.allowAutonomousSoloPlay = !duoBusyNow && !rightPhysics.isSoloPlaying && rightPhysics.bellyUpBlend <= 0.01
        rightPhysics.allowAutonomousSoloPlay = !duoBusyNow && !leftPhysics.isSoloPlaying && leftPhysics.bellyUpBlend <= 0.01

        // Step both buddies' physics (poll global mouse once on leftPhysics to avoid double velocity decay!)
        leftPhysics.step(dt: dt, windowFrameInScreen: windowFrameInScreen, pollGlobalMouse: true)
        rightPhysics.step(dt: dt, windowFrameInScreen: windowFrameInScreen, pollGlobalMouse: false)

        // Sync back any local interactions triggered inside CatPhysics.step (e.g. tail hover)
        leftLastActiveTime = max(leftLastActiveTime, leftPhysics.lastLocalInteractTime)
        rightLastActiveTime = max(rightLastActiveTime, rightPhysics.lastLocalInteractTime)

        // Update floating duo hearts & impact starbursts
        for i in duoSparks.indices.reversed() {
            duoSparks[i].age += dt
            duoSparks[i].position.x += duoSparks[i].velocity.x * dt
            duoSparks[i].position.y += duoSparks[i].velocity.y * dt
            if duoSparks[i].isImpact {
                duoSparks[i].velocity.x *= max(0, 1.0 - dt * 4.5)
                duoSparks[i].velocity.y *= max(0, 1.0 - dt * 4.5)
            } else {
                duoSparks[i].velocity.x *= max(0, 1.0 - dt * 1.4)
            }
            if duoSparks[i].age >= duoSparks[i].lifetime {
                duoSparks.remove(at: i)
            }
        }

        stepChristmasStage(dt: dt, windowFrameInScreen: windowFrameInScreen)
    }

    private func stepChristmasStage(dt: CGFloat, windowFrameInScreen: CGRect) {
        let settings = CatSettings.shared
        let isDuo = settings.duoMode
        let spacing = settings.duoSpacing.points
        let settled = isDeeplySettled

        var cursorInDeskSpace: CGPoint? = nil
        if settings.effectiveChristmasActive && !settled {
            let engine = InputEngine.shared
            let now = CACurrentMediaTime()
            let mouseLoc = engine.lastMouseLocation
            if (now - engine.lastMouseMoveTime) < 1.5
                && windowFrameInScreen.width > 1
                && windowFrameInScreen.height > 1
                && windowFrameInScreen.contains(mouseLoc) {
                let canvasSize = isDuo
                    ? CGSize(width: 368.0 + spacing, height: 320.0)
                    : CatPhysics.soloCanvasSize
                let rawX = (mouseLoc.x - windowFrameInScreen.minX) / windowFrameInScreen.width * canvasSize.width
                let canvasY = (windowFrameInScreen.maxY - mouseLoc.y) / windowFrameInScreen.height * canvasSize.height
                let unflippedX = settings.flipHorizontal ? (canvasSize.width - rawX) : rawX
                let kbOffsetX: CGFloat = isDuo ? (4.0 + 0.5 * spacing) : 0.0
                cursorInDeskSpace = CGPoint(x: unflippedX - kbOffsetX, y: canvasY)
            }
        }

        ChristmasStageController.shared.step(
            dt: dt,
            isDuo: isDuo,
            duoSpacing: spacing,
            isDeeplySettled: settled,
            cursorInDeskSpace: cursorInDeskSpace
        )
    }

    // MARK: - Interaction Choreography

    private func smoothEnvelope(_ p: CGFloat, fadeIn: CGFloat, fadeOut: CGFloat) -> CGFloat {
        if p < fadeIn {
            let u = max(0, min(1, p / max(0.001, fadeIn)))
            return u * u * (3 - 2 * u)
        } else if p > 1.0 - fadeOut {
            let u = max(0, min(1, (1.0 - p) / max(0.001, fadeOut)))
            return u * u * (3 - 2 * u)
        }
        return 1.0
    }

    private func applyActiveInteraction(dt: CGFloat, spacing S: CGFloat) {
        let p = interactionProgress
        let midX: CGFloat = 188.0 + 0.5 * S
        sparkCooldown = max(0, sparkCooldown - dt)

        switch interactionKind {
        case .none:
            break

        case .snuggle:
            // 3.8s: lean inward cheek-to-cheek (`contactSpacing = 54`), blissful squint, warm pink hearts at `midX`
            let contactSpacing: CGFloat = 54.0
            let travel = max(0, (S - contactSpacing) * 0.5)
            let env = smoothEnvelope(p, fadeIn: 0.16, fadeOut: 0.22)
            leftPhysics.duoBodyShiftOffset = travel * env
            rightPhysics.duoBodyShiftOffset = -travel * env

            leftPhysics.duoHeadYawOverride = 0.42 * env
            rightPhysics.duoHeadYawOverride = -0.42 * env
            leftPhysics.duoHeadTiltOverride = 0.16 * env
            rightPhysics.duoHeadTiltOverride = -0.16 * env

            leftPhysics.duoSnuggleSquint = 0.92 * env
            rightPhysics.duoSnuggleSquint = 0.92 * env
            leftPhysics.duoEarFoldBoost = 0.35 * env
            rightPhysics.duoEarFoldBoost = 0.35 * env

            if p >= 0.14 && p <= 0.84 && sparkCooldown <= 0 {
                sparkCooldown = 0.56
                spawnHeart(
                    at: CGPoint(
                        x: midX + CGFloat.random(in: -14...14),
                        y: 124 + CGFloat.random(in: -10...12)
                    )
                )
            }

        case .playFight:
            // 4.2s: hop inward to `contactSpacing = 76`, instigator rapid-fire baps partner's cheek,
            // victim flattens ears/dodges & slaps back, comic golden starburst sparks pop at `midX`!
            let contactSpacing: CGFloat = 76.0
            let travel = max(0, (S - contactSpacing) * 0.5)
            let hopEnv = smoothEnvelope(p, fadeIn: 0.16, fadeOut: 0.14)
            let instigator = instigatorIsLeft ? leftPhysics : rightPhysics
            let victim = instigatorIsLeft ? rightPhysics : leftPhysics
            let dir: CGFloat = instigatorIsLeft ? 1.0 : -1.0

            if p < 0.18 {
                // Wind-up lock-on & hop inward
                let u = p / 0.18
                instigator.duoHuntBoost = 0.95 * u
                instigator.duoBodyShiftOffset = dir * (travel * hopEnv + 7.0 * u)
                victim.duoBodyShiftOffset = -dir * travel * hopEnv
                instigator.duoHeadYawOverride = dir * 0.78 * u
                victim.duoHeadYawOverride = -dir * 0.55 * u
            } else if p < 0.56 {
                // Rapid-fire bap-bap-bap!
                let phase = (p - 0.18) / 0.38
                let bapWave = sin(phase * .pi * 7.0)
                let strike = max(0, bapWave)

                instigator.duoHuntBoost = 1.0
                instigator.duoBodyShiftOffset = dir * (travel + 9.0 + strike * 3.0)
                instigator.duoHeadYawOverride = dir * 0.85
                instigator.duoHeadTiltOverride = dir * (-0.08 + strike * 0.10)

                if instigatorIsLeft {
                    leftPhysics.duoPawOverride.right = CGPoint(x: 214 + travel + strike * 32, y: 158 - strike * 26)
                } else {
                    rightPhysics.duoPawOverride.left = CGPoint(x: 154 - travel - strike * 32, y: 158 - strike * 26)
                }

                victim.duoEarFoldBoost = 0.78
                victim.duoAngerBoost = 0.65
                victim.duoBodyShiftOffset = -dir * travel + dir * (8.0 + strike * 7.0)
                victim.duoHeadYawOverride = -dir * 0.65
                victim.duoHeadTiltOverride = dir * (0.14 + strike * 0.12)

                if bapWave > 0.84 && sparkCooldown <= 0 {
                    sparkCooldown = 0.22
                    spawnImpactBurst(at: CGPoint(x: midX + dir * 10, y: 132 + CGFloat.random(in: -10...10)))
                    victim.earTwitch.velocity += dir * 4.5
                }
            } else if p < 0.86 {
                // Victim slaps back!
                let phase = (p - 0.56) / 0.30
                let counterWave = sin(phase * .pi * 5.0)
                let strike = max(0, counterWave)

                victim.duoAngerBoost = 0.95
                victim.duoHuntBoost = 0.75
                victim.duoEarFoldBoost = 0.45
                victim.duoBodyShiftOffset = -dir * (travel + 8.0 + strike * 3.0)
                victim.duoHeadYawOverride = -dir * 0.85
                victim.duoHeadTiltOverride = -dir * (-0.06 + strike * 0.10)

                if instigatorIsLeft {
                    rightPhysics.duoPawOverride.left = CGPoint(x: 154 - travel - strike * 32, y: 158 - strike * 26)
                } else {
                    leftPhysics.duoPawOverride.right = CGPoint(x: 214 + travel + strike * 32, y: 158 - strike * 26)
                }

                instigator.duoEarFoldBoost = 0.68
                instigator.duoBodyShiftOffset = dir * travel - dir * (8.0 + strike * 7.0)
                instigator.duoHeadYawOverride = dir * 0.60
                instigator.duoHeadTiltOverride = -dir * (0.14 + strike * 0.12)

                if counterWave > 0.84 && sparkCooldown <= 0 {
                    sparkCooldown = 0.22
                    spawnImpactBurst(at: CGPoint(x: midX - dir * 10, y: 132 + CGFloat.random(in: -10...10)))
                    instigator.earTwitch.velocity -= dir * 4.5
                }
            } else {
                // Smooth settle back to spacing S
                let u = max(0, 1.0 - (p - 0.86) / 0.14)
                instigator.duoBodyShiftOffset = dir * travel * hopEnv
                victim.duoBodyShiftOffset = -dir * travel * hopEnv
                instigator.duoEarFoldBoost = 0.30 * u
                victim.duoAngerBoost = 0.35 * u
                instigator.duoHeadYawOverride = dir * 0.35 * u
                victim.duoHeadYawOverride = -dir * 0.35 * u
            }

        case .boopPlay:
            // 3.2s: lean inward to `contactSpacing = 78`, gently poke partner's shoulder & tilt head curiously
            let contactSpacing: CGFloat = 78.0
            let travel = max(0, (S - contactSpacing) * 0.5)
            let poker = instigatorIsLeft ? leftPhysics : rightPhysics
            let partner = instigatorIsLeft ? rightPhysics : leftPhysics
            let dir: CGFloat = instigatorIsLeft ? 1.0 : -1.0

            let pokeEnv = smoothEnvelope(p, fadeIn: 0.15, fadeOut: 0.20)
            poker.duoBodyShiftOffset = dir * (travel + 7.0) * pokeEnv
            partner.duoBodyShiftOffset = -dir * travel * pokeEnv
            poker.duoHeadYawOverride = dir * 0.65 * pokeEnv
            poker.duoHeadTiltOverride = -dir * 0.18 * pokeEnv

            if p >= 0.18 && p <= 0.78 {
                let phase = (p - 0.18) / 0.60
                let wave = sin(phase * .pi * 3.0)
                let boopPulse = max(0, wave)

                if instigatorIsLeft {
                    leftPhysics.duoPawOverride.right = CGPoint(x: 214 + travel + boopPulse * 20, y: 192 - boopPulse * 14)
                } else {
                    rightPhysics.duoPawOverride.left = CGPoint(x: 154 - travel - boopPulse * 20, y: 192 - boopPulse * 14)
                }

                if wave > 0.88 && sparkCooldown <= 0 && boopTwitchCount < 2 {
                    sparkCooldown = 0.45
                    boopTwitchCount += 1
                    partner.earTwitch.velocity += dir * 4.2
                }
            }

            if p >= 0.26 {
                let reactEnv = smoothEnvelope((p - 0.26) / 0.74, fadeIn: 0.20, fadeOut: 0.25)
                partner.duoHeadYawOverride = -dir * 0.68 * reactEnv
                partner.duoHeadTiltOverride = dir * 0.16 * reactEnv
                if p >= 0.52 && p <= 0.86 {
                    partner.duoSnuggleSquint = 0.48 * reactEnv
                    if !boopHeartSpawned {
                        boopHeartSpawned = true
                        spawnHeart(at: CGPoint(x: midX, y: 128))
                    }
                }
            }

        case .snowballToss:
            // 3.6s: playful Duo snowball toss & return volley!
            let instigator = instigatorIsLeft ? leftPhysics : rightPhysics
            let target = instigatorIsLeft ? rightPhysics : leftPhysics
            let dir: CGFloat = instigatorIsLeft ? 1.0 : -1.0
            let env = smoothEnvelope(p, fadeIn: 0.10, fadeOut: 0.12)

            instigator.duoHeadYawOverride = dir * 0.72 * env
            target.duoHeadYawOverride = -dir * 0.65 * env

            if p < 0.26 {
                // 0.0...0.26: Instigator packs snow with inner paw, turning toward partner
                let packU = p / 0.26
                let packBounce = abs(sin(packU * .pi * 3.0)) * 7.0
                instigator.duoHuntBoost = 0.65 * packU
                instigator.duoHeadPitchOverride = 0.22 * (1.0 - packU * 0.6)
                instigator.duoHeadTiltOverride = -dir * 0.10 * packU
                if instigatorIsLeft {
                    leftPhysics.duoPawOverride.right = CGPoint(x: 214, y: 234 - packBounce)
                } else {
                    rightPhysics.duoPawOverride.left = CGPoint(x: 154, y: 234 - packBounce)
                }
            } else if p < 0.44 {
                // ~0.26: Instigator lobs paw forward & spawns first snowball arc
                let lobU = min(1.0, (p - 0.26) / 0.14)
                let lobArc = sin(lobU * .pi)
                instigator.duoHuntBoost = 0.85 * (1.0 - lobU * 0.5)
                instigator.duoHeadPitchOverride = -0.18 * lobArc
                instigator.duoHeadTiltOverride = dir * 0.12 * lobArc
                if instigatorIsLeft {
                    leftPhysics.duoPawOverride.right = CGPoint(x: 218 + lobArc * 16, y: 204 - lobArc * 36)
                } else {
                    rightPhysics.duoPawOverride.left = CGPoint(x: 150 - lobArc * 16, y: 204 - lobArc * 36)
                }

                if !snowballFirstLaunched {
                    snowballFirstLaunched = true
                    let instigatorPawWorld = CGPoint(
                        x: instigator.worldOffsetX + (instigatorIsLeft ? 228.0 : 140.0),
                        y: 174.0
                    )
                    let targetCrownWorld = CGPoint(
                        x: target.worldOffsetX + CatPhysics.seatAnchor.x + target.bodyShiftX.value,
                        y: 100.0 + target.headOffsetY.value
                    )
                    ChristmasStageController.shared.spawnDuoSnowball(
                        from: instigatorPawWorld,
                        to: targetCrownWorld,
                        duration: 0.48
                    )
                    instigator.earTwitch.velocity += dir * 3.2
                }
            }

            // First snowball impact on target's crown (~0.39 = 0.26 + 0.48 / 3.6)
            if p >= 0.39 && p < 0.54 {
                let recoilU = (p - 0.39) / 0.15
                let recoilEnv = sin(recoilU * .pi)
                target.duoEarFoldBoost = 0.55 * recoilEnv
                target.duoSnuggleSquint = 0.72 * recoilEnv
                target.duoHeadTiltOverride = dir * 0.24 * recoilEnv
                target.duoHeadPitchOverride = -0.16 * recoilEnv
                if !snowballFirstImpactReacted {
                    snowballFirstImpactReacted = true
                    target.earTwitch.velocity += dir * 5.0
                    target.bodySquash.velocity -= 1.2
                    let hitPt = CGPoint(
                        x: target.worldOffsetX + CatPhysics.seatAnchor.x + target.bodyShiftX.value,
                        y: 102.0 + target.headOffsetY.value
                    )
                    spawnImpactBurst(at: hitPt)
                }
            }

            // ~0.52...0.82: Target packs snow & lobs playful return snowball at ~0.62
            if p >= 0.52 && p < 0.62 {
                let packU = (p - 0.52) / 0.10
                let packBounce = abs(sin(packU * .pi * 2.0)) * 7.0
                target.duoHuntBoost = 0.75 * packU
                target.duoHeadPitchOverride = 0.20 * (1.0 - packU * 0.5)
                target.duoHeadTiltOverride = dir * 0.10 * packU
                if instigatorIsLeft {
                    rightPhysics.duoPawOverride.left = CGPoint(x: 154, y: 234 - packBounce)
                } else {
                    leftPhysics.duoPawOverride.right = CGPoint(x: 214, y: 234 - packBounce)
                }
            } else if p >= 0.62 && p < 0.82 {
                let lobU = min(1.0, (p - 0.62) / 0.16)
                let lobArc = sin(lobU * .pi)
                target.duoHuntBoost = 0.85 * (1.0 - lobU * 0.5)
                target.duoHeadPitchOverride = -0.18 * lobArc
                target.duoHeadTiltOverride = -dir * 0.12 * lobArc
                if instigatorIsLeft {
                    rightPhysics.duoPawOverride.left = CGPoint(x: 150 - lobArc * 16, y: 204 - lobArc * 36)
                } else {
                    leftPhysics.duoPawOverride.right = CGPoint(x: 218 + lobArc * 16, y: 204 - lobArc * 36)
                }

                if !snowballReturnLaunched {
                    snowballReturnLaunched = true
                    let targetPawWorld = CGPoint(
                        x: target.worldOffsetX + (instigatorIsLeft ? 140.0 : 228.0),
                        y: 174.0
                    )
                    let instigatorCrownWorld = CGPoint(
                        x: instigator.worldOffsetX + CatPhysics.seatAnchor.x + instigator.bodyShiftX.value,
                        y: 100.0 + instigator.headOffsetY.value
                    )
                    ChristmasStageController.shared.spawnDuoSnowball(
                        from: targetPawWorld,
                        to: instigatorCrownWorld,
                        duration: 0.48
                    )
                    target.earTwitch.velocity -= dir * 3.2
                }
            }

            // ~0.74: Return snowball impact on instigator's crown!
            if p >= 0.74 && p < 0.92 {
                let recoilU = (p - 0.74) / 0.18
                let recoilEnv = sin(recoilU * .pi)
                instigator.duoEarFoldBoost = 0.55 * recoilEnv
                instigator.duoSnuggleSquint = 0.75 * recoilEnv
                instigator.duoHeadTiltOverride = -dir * 0.24 * recoilEnv
                instigator.duoHeadPitchOverride = -0.16 * recoilEnv
                if !snowballReturnImpactReacted {
                    snowballReturnImpactReacted = true
                    instigator.earTwitch.velocity -= dir * 5.2
                    instigator.bodySquash.velocity -= 1.2
                    let hitPt = CGPoint(
                        x: instigator.worldOffsetX + CatPhysics.seatAnchor.x + instigator.bodyShiftX.value,
                        y: 102.0 + instigator.headOffsetY.value
                    )
                    spawnImpactBurst(at: hitPt)
                }
            }
        }
    }

    private func spawnHeart(at pt: CGPoint) {
        duoSparks.append(DuoSpark(
            position: pt,
            velocity: CGPoint(x: CGFloat.random(in: -12...12), y: CGFloat.random(in: -32 ... -22)),
            age: 0,
            lifetime: 1.35,
            isHeart: true,
            isImpact: false
        ))
        if duoSparks.count > 16 {
            duoSparks.removeFirst(duoSparks.count - 16)
        }
    }

    private func spawnImpactBurst(at pt: CGPoint) {
        for _ in 0..<2 {
            let angle = CGFloat.random(in: 0...(2 * .pi))
            let speed = CGFloat.random(in: 24...52)
            duoSparks.append(DuoSpark(
                position: CGPoint(
                    x: pt.x + CGFloat.random(in: -5...5),
                    y: pt.y + CGFloat.random(in: -5...5)
                ),
                velocity: CGPoint(x: cos(angle) * speed, y: sin(angle) * speed - 8),
                age: 0,
                lifetime: 0.45,
                isHeart: false,
                isImpact: true
            ))
        }
        if duoSparks.count > 16 {
            duoSparks.removeFirst(duoSparks.count - 16)
        }
    }
}
