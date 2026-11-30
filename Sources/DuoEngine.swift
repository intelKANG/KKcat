import Foundation
import CoreGraphics
import QuartzCore

// MARK: - Duo Social Interaction Types

enum DuoInteractionKind: Equatable {
    case none
    case snuggle
    case playFight
    case boopPlay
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

    // Spacebar alternation & burst tracking
    private var spaceTurnIsLeft: Bool = true
    private var lastSpaceTime: CFTimeInterval = 0
    private var lastKeyDownTime: CFTimeInterval = 0
    private var rapidKeyBurstCount: Int = 0

    private static func randomCooldown(for frequency: DuoActivityFrequency) -> CGFloat {
        switch frequency {
        case .quiet:  return CGFloat.random(in: 95.0...150.0)
        case .normal: return CGFloat.random(in: 35.0...60.0)
        case .lively: return CGFloat.random(in: 14.0...26.0)
        }
    }

    init() {
        let freq = CatSettings.shared.duoFrequency
        self.lastObservedFrequency = freq
        self.nextAutoInteractionTimer = Self.randomCooldown(for: freq)

        let settings = CatSettings.shared
        let left = CatPhysics()
        left.duoRole = settings.duoMode ? .left : .solo
        left.phaseOffset = 0
        left.applySettingsCoat(settings.coatTheme)
        self.leftPhysics = left

        let right = CatPhysics()
        right.duoRole = .right
        right.phaseOffset = 1.9
        right.applySettingsCoat(settings.partnerCoatTheme)
        self.rightPhysics = right
    }

    // MARK: - Input Routing

    func routeKeyDown(_ key: PhysicalKey, at timestamp: CFTimeInterval? = nil) {
        let now = timestamp ?? CACurrentMediaTime()

        guard CatSettings.shared.duoMode else {
            leftPhysics.duoRole = .solo
            leftPhysics.triggerKeyDown(key, at: now)
            return
        }

        leftPhysics.duoRole = .left
        rightPhysics.duoRole = .right

        // Track typing bursts to gracefully interrupt playFight / boopPlay when user starts typing hard
        if now - lastKeyDownTime < 0.28 {
            rapidKeyBurstCount += 1
        } else {
            rapidKeyBurstCount = 1
        }
        lastKeyDownTime = now

        if (interactionKind == .playFight || interactionKind == .boopPlay),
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
                leftPhysics.triggerKeyDown(key, at: now, spawnBadge: true)
                rightPhysics.triggerKeyDown(key, at: now, spawnBadge: false)
            } else {
                spaceTurnIsLeft.toggle()
                if spaceTurnIsLeft {
                    leftPhysics.duoAssignedSpace = true
                    rightPhysics.duoAssignedSpace = false
                    leftPhysics.triggerKeyDown(key, at: now, spawnBadge: true)
                } else {
                    leftPhysics.duoAssignedSpace = false
                    rightPhysics.duoAssignedSpace = true
                    rightPhysics.triggerKeyDown(key, at: now, spawnBadge: false)
                    leftPhysics.recordExternalKeyGlowAndBadge(key, at: now)
                }
            }
            return
        }

        if key.prefersLeftPaw {
            leftPhysics.triggerKeyDown(key, at: now, spawnBadge: true)
        } else {
            rightPhysics.triggerKeyDown(key, at: now, spawnBadge: false)
            leftPhysics.recordExternalKeyGlowAndBadge(key, at: now)
        }
    }

    func routeMouseClick(button: Int, isDown: Bool) {
        leftPhysics.triggerMouseClick(button: button, isDown: isDown)
        if CatSettings.shared.duoMode && isDown {
            rightPhysics.wakeGently()
        }
    }

    func setDragging(_ dragging: Bool, dragDx: CGFloat = 0, dragDy: CGFloat = 0) {
        leftPhysics.setDragging(dragging, dragDx: dragDx, dragDy: dragDy)
        if CatSettings.shared.duoMode {
            rightPhysics.setDragging(dragging, dragDx: dragDx, dragDy: dragDy)
            if dragging && interactionKind != .none {
                cancelActiveInteraction()
            }
        }
    }

    // MARK: - Social Interactions

    /// Unified double-click playful interaction: triggers a duo social interaction in Duo Mode,
    /// or a joyful solo play bounce/wave in Solo Mode.
    func triggerInteractivePlay() {
        let settings = CatSettings.shared
        if settings.duoMode {
            triggerRandomInteraction()
        } else {
            leftPhysics.applySettingsCoat(settings.coatTheme)
            leftPhysics.triggerSoloPlayInteraction()
        }
    }

    func triggerRandomInteraction() {
        triggerInteraction(preferPartner: nil)
    }

    func triggerInteraction(preferPartner: Bool? = nil) {
        let settings = CatSettings.shared
        leftPhysics.applySettingsCoat(settings.coatTheme)
        rightPhysics.applySettingsCoat(settings.partnerCoatTheme)

        guard settings.duoMode else {
            leftPhysics.duoRole = .solo
            leftPhysics.triggerSoloPlayInteraction()
            return
        }

        if interactionKind == .none {
            if preferPartner == true && rightPhysics.assignedCoat == .silverShaded {
                let shouldSolo = rightPhysics.milkeeExclusiveIntroRemaining > 0 || Double.random(in: 0..<1) < 0.65
                if shouldSolo {
                    rightPhysics.triggerSoloPlayInteraction()
                    return
                }
            } else if preferPartner == false && leftPhysics.assignedCoat == .silverShaded {
                let shouldSolo = leftPhysics.milkeeExclusiveIntroRemaining > 0 || Double.random(in: 0..<1) < 0.65
                if shouldSolo {
                    leftPhysics.triggerSoloPlayInteraction()
                    return
                }
            }
        }

        triggerDuoSocialInteraction(automatic: false)
    }

    private func triggerDuoSocialInteraction(automatic: Bool) {
        guard CatSettings.shared.duoMode else { return }

        let freq = CatSettings.shared.duoFrequency
        let allKinds: [DuoInteractionKind]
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
        interactionKind = kind
        lastInteractionKind = kind
        interactionElapsed = 0
        interactionProgress = 0
        sparkCooldown = 0
        boopHeartSpawned = false
        boopTwitchCount = 0
        instigatorIsLeft = Bool.random()
        let freq = CatSettings.shared.duoFrequency
        lastObservedFrequency = freq
        nextAutoInteractionTimer = Self.randomCooldown(for: freq)

        switch kind {
        case .snuggle:   interactionDuration = 3.8
        case .playFight: interactionDuration = 4.2
        case .boopPlay:  interactionDuration = 3.2
        case .none:      interactionDuration = 0
        }

        leftPhysics.wakeGently()
        rightPhysics.wakeGently()
    }

    private func cancelActiveInteraction() {
        interactionKind = .none
        interactionElapsed = 0
        interactionProgress = 0
        interactionDuration = 0
        clearDuoOverrides(on: leftPhysics)
        clearDuoOverrides(on: rightPhysics)
    }

    private func clearDuoOverrides(on physics: CatPhysics) {
        physics.duoPawOverride = (nil, nil)
        physics.duoBodyShiftOffset = 0
        physics.duoHeadYawOverride = nil
        physics.duoHeadTiltOverride = nil
        physics.duoEarFoldBoost = 0
        physics.duoAngerBoost = 0
        physics.duoHuntBoost = 0
        physics.duoSnuggleSquint = 0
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
            leftPhysics.applySettingsCoat(settings.coatTheme)
            leftPhysics.isDuoInteractionActive = false
            clearDuoOverrides(on: leftPhysics)
            leftPhysics.step(dt: dt, windowFrameInScreen: windowFrameInScreen, pollGlobalMouse: true)
            return
        }

        leftPhysics.duoRole = .left
        rightPhysics.duoRole = .right
        leftPhysics.applySettingsCoat(settings.coatTheme)
        rightPhysics.applySettingsCoat(settings.partnerCoatTheme)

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

        // Reset transient duo overrides each frame before applying active social state
        clearDuoOverrides(on: leftPhysics)
        clearDuoOverrides(on: rightPhysics)

        // Auto-schedule random social interactions when awake & idle
        let lastAnyActivity = max(engine.lastKeyActivityTime, engine.lastMouseMoveTime)
        let idleSeconds = lastAnyActivity > 0 ? (now - lastAnyActivity) : 10.0

        if interactionKind == .none {
            if engine.activeKeys.isEmpty
                && !isAnySoloPlaying
                && idleSeconds > 3.0
                && leftPhysics.sleepiness < 0.45
                && rightPhysics.sleepiness < 0.45 {
                nextAutoInteractionTimer -= dt
                if nextAutoInteractionTimer <= 0 {
                    triggerDuoSocialInteraction(automatic: true)
                }
            }
        }

        // Advance active interaction or snuggleNap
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
                applyActiveInteraction(dt: dt)
            }
        } else {
            // Snuggle nap: shift both slightly inward (±6pt) while curled up sleepy together!
            let minSleep = min(leftPhysics.sleepiness, rightPhysics.sleepiness)
            if minSleep > 0.65 {
                let napBlend = min(1.0, (minSleep - 0.65) / 0.30)
                leftPhysics.duoBodyShiftOffset = 6.0 * napBlend
                rightPhysics.duoBodyShiftOffset = -6.0 * napBlend
            }
        }

        let duoActiveNow = (interactionKind != .none)
        leftPhysics.isDuoInteractionActive = duoActiveNow
        rightPhysics.isDuoInteractionActive = duoActiveNow

        // Step both buddies' physics (poll global mouse once on leftPhysics to avoid double velocity decay!)
        leftPhysics.step(dt: dt, windowFrameInScreen: windowFrameInScreen, pollGlobalMouse: true)
        rightPhysics.step(dt: dt, windowFrameInScreen: windowFrameInScreen, pollGlobalMouse: false)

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

    private func applyActiveInteraction(dt: CGFloat) {
        let p = interactionProgress
        sparkCooldown = max(0, sparkCooldown - dt)

        switch interactionKind {
        case .none:
            break

        case .snuggle:
            // 3.8s: lean inward cheek-to-cheek, blissful squint, warm pink hearts floating between heads
            let env = smoothEnvelope(p, fadeIn: 0.16, fadeOut: 0.22)
            leftPhysics.duoBodyShiftOffset = 14.0 * env
            rightPhysics.duoBodyShiftOffset = -14.0 * env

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
                        x: 228 + CGFloat.random(in: -14...14),
                        y: 124 + CGFloat.random(in: -10...12)
                    )
                )
            }

        case .playFight:
            // 4.2s: instigator dilates hunting pupils & rapid-fire baps partner's cheek,
            // victim flattens ears/dodges & slaps back, comic golden starburst sparks pop between them!
            let instigator = instigatorIsLeft ? leftPhysics : rightPhysics
            let victim = instigatorIsLeft ? rightPhysics : leftPhysics
            let dir: CGFloat = instigatorIsLeft ? 1.0 : -1.0

            if p < 0.18 {
                // Wind-up lock-on
                let u = p / 0.18
                instigator.duoHuntBoost = 0.95 * u
                instigator.duoBodyShiftOffset = dir * 7.0 * u
                instigator.duoHeadYawOverride = dir * 0.78 * u
                victim.duoHeadYawOverride = -dir * 0.55 * u
            } else if p < 0.56 {
                // Rapid-fire bap-bap-bap!
                let phase = (p - 0.18) / 0.38
                let bapWave = sin(phase * .pi * 7.0)
                let strike = max(0, bapWave)

                instigator.duoHuntBoost = 1.0
                instigator.duoBodyShiftOffset = dir * (9.0 + strike * 3.0)
                instigator.duoHeadYawOverride = dir * 0.85
                instigator.duoHeadTiltOverride = dir * (-0.08 + strike * 0.10)

                if instigatorIsLeft {
                    leftPhysics.duoPawOverride.right = CGPoint(x: 214 + strike * 32, y: 158 - strike * 26)
                } else {
                    rightPhysics.duoPawOverride.left = CGPoint(x: 154 - strike * 32, y: 158 - strike * 26)
                }

                victim.duoEarFoldBoost = 0.78
                victim.duoAngerBoost = 0.65
                victim.duoBodyShiftOffset = dir * (8.0 + strike * 7.0)
                victim.duoHeadYawOverride = -dir * 0.65
                victim.duoHeadTiltOverride = dir * (0.14 + strike * 0.12)

                if bapWave > 0.84 && sparkCooldown <= 0 {
                    sparkCooldown = 0.22
                    spawnImpactBurst(at: CGPoint(x: 228 + dir * 10, y: 132 + CGFloat.random(in: -10...10)))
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
                victim.duoBodyShiftOffset = -dir * (8.0 + strike * 3.0)
                victim.duoHeadYawOverride = -dir * 0.85
                victim.duoHeadTiltOverride = -dir * (-0.06 + strike * 0.10)

                if instigatorIsLeft {
                    rightPhysics.duoPawOverride.left = CGPoint(x: 154 - strike * 32, y: 158 - strike * 26)
                } else {
                    leftPhysics.duoPawOverride.right = CGPoint(x: 214 + strike * 32, y: 158 - strike * 26)
                }

                instigator.duoEarFoldBoost = 0.68
                instigator.duoBodyShiftOffset = -dir * (8.0 + strike * 7.0)
                instigator.duoHeadYawOverride = dir * 0.60
                instigator.duoHeadTiltOverride = -dir * (0.14 + strike * 0.12)

                if counterWave > 0.84 && sparkCooldown <= 0 {
                    sparkCooldown = 0.22
                    spawnImpactBurst(at: CGPoint(x: 228 - dir * 10, y: 132 + CGFloat.random(in: -10...10)))
                    instigator.earTwitch.velocity -= dir * 4.5
                }
            } else {
                // Smooth settle back to neutral
                let u = max(0, 1.0 - (p - 0.86) / 0.14)
                instigator.duoEarFoldBoost = 0.30 * u
                victim.duoAngerBoost = 0.35 * u
                instigator.duoHeadYawOverride = dir * 0.35 * u
                victim.duoHeadYawOverride = -dir * 0.35 * u
            }

        case .boopPlay:
            // 3.2s: one gently pokes partner's shoulder & tilts head curiously, partner looks back & twitches ears
            let poker = instigatorIsLeft ? leftPhysics : rightPhysics
            let partner = instigatorIsLeft ? rightPhysics : leftPhysics
            let dir: CGFloat = instigatorIsLeft ? 1.0 : -1.0

            let pokeEnv = smoothEnvelope(p, fadeIn: 0.15, fadeOut: 0.20)
            poker.duoBodyShiftOffset = dir * 7.0 * pokeEnv
            poker.duoHeadYawOverride = dir * 0.65 * pokeEnv
            poker.duoHeadTiltOverride = -dir * 0.18 * pokeEnv

            if p >= 0.18 && p <= 0.78 {
                let phase = (p - 0.18) / 0.60
                let wave = sin(phase * .pi * 3.0)
                let boopPulse = max(0, wave)

                if instigatorIsLeft {
                    leftPhysics.duoPawOverride.right = CGPoint(x: 214 + boopPulse * 20, y: 192 - boopPulse * 14)
                } else {
                    rightPhysics.duoPawOverride.left = CGPoint(x: 154 - boopPulse * 20, y: 192 - boopPulse * 14)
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
                        spawnHeart(at: CGPoint(x: 228, y: 128))
                    }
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
