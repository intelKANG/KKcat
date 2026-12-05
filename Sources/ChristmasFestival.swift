import Foundation
import CoreGraphics
import QuartzCore
import CoreText

// MARK: - Seasonal Mode, Calendar & Gift Prizes

/// User-selectable activation policy for the seasonal Christmas festival experience.
enum ChristmasMode: String, CaseIterable {
    case auto = "auto"
    case on = "on"
    case off = "off"
}

/// Calendar helper defining the automatic Dec 20–27 festival window and Dec 24–25 sleigh nights.
enum HolidayCalendar {
    static func isWithinChristmasWindow(_ date: Date = Date(), calendar: Calendar = .autoupdatingCurrent) -> Bool {
        let comps = calendar.dateComponents([.month, .day], from: date)
        guard let month = comps.month, let day = comps.day else { return false }
        return month == 12 && (20...27).contains(day)
    }

    static func isChristmasEveOrDay(_ date: Date = Date(), calendar: Calendar = .autoupdatingCurrent) -> Bool {
        let comps = calendar.dateComponents([.month, .day], from: date)
        guard let month = comps.month, let day = comps.day else { return false }
        return month == 12 && (day == 24 || day == 25)
    }

    static func isChristmasActive(
        mode: ChristmasMode,
        now: Date = Date(),
        calendar: Calendar = .autoupdatingCurrent
    ) -> Bool {
        switch mode {
        case .on:   return true
        case .off:  return false
        case .auto: return isWithinChristmasWindow(now, calendar: calendar)
        }
    }
}

/// Collectible blind-box keepsakes unlocked during interactive Christmas blind-box unwrapping.
enum ChristmasGiftPrize: Int, CaseIterable {
    case tunaCan = 0
    case windupSnowman = 1
    case gingerbreadCat = 2
    case candyCane = 3
    case snowGlobe = 4
    case goldenLuckyCat = 5

    var isSecretRare: Bool { self == .goldenLuckyCat }
    var localizedName: String { L10n.christmasGiftPrizeName(self) }
}

/// Persistent interactive blind-box & desk keepsake lifecycle phase.
enum InteractiveGiftPhase: Equatable {
    case hidden
    case waitingUnopened
    case pouncedOnce
    case unwrappedBurst
    case keepsakeResting
}

/// Outcome returned when the user clicks the active interactive blind box or resting desk keepsake.
enum GiftClickOutcome: Equatable {
    case none
    case pounced
    case unwrapped(ChristmasGiftPrize, isNew: Bool)
    case keepsakeTapped(ChristmasGiftPrize)
}

/// Lightweight celebratory confetti particle emitted when a blind box pops open.
struct GiftConfettiParticle {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var size: CGFloat
    var rotation: CGFloat
    var rotSpeed: CGFloat
    var age: CGFloat
    var lifetime: CGFloat
    var colorIndex: Int
}

// MARK: - Festival Stage Simulation Controller

/// Pooled, zero-allocation-in-steady-state simulation engine for all Christmas festival
/// desk props, warm candle-lit snowfall, garland pendulums, sky events, and Duo snowballs.
final class ChristmasStageController {
    static let shared = ChristmasStageController()

    static let snowflakeCount = 16
    static let garlandBulbCount = 12
    private static let maxBurstSpecks = 48
    private static let maxSnowballs = 4
    private static let keysPerOrnament = 120

    struct SnowflakeParticle {
        var x: CGFloat
        var y: CGFloat
        var vx: CGFloat
        var vy: CGFloat
        var size: CGFloat
        var alpha: CGFloat
        var swayPhase: CGFloat
        var swaySpeed: CGFloat
        var swayAmp: CGFloat
        var rotation: CGFloat
        var rotSpeed: CGFloat
        var layer: Int // 0 = warm bokeh halo, 1 = mid warm flake, 2 = crisp 6-arm crystal
    }

    struct SnowBurstSpeck {
        var x: CGFloat
        var y: CGFloat
        var vx: CGFloat
        var vy: CGFloat
        var size: CGFloat
        var age: CGFloat
        var lifetime: CGFloat
        var warmTint: Bool
    }

    enum SkyEventKind {
        case shootingStar
        case sleigh
    }

    struct SkyEvent {
        let kind: SkyEventKind
        let startPoint: CGPoint
        let endPoint: CGPoint
        let arcLift: CGFloat
        let duration: CGFloat
        var elapsed: CGFloat

        var progress: CGFloat {
            duration > 0.001 ? max(0, min(1, elapsed / duration)) : 1
        }

        var currentPoint: CGPoint {
            let t = progress
            let x = startPoint.x + (endPoint.x - startPoint.x) * t
            let linearY = startPoint.y + (endPoint.y - startPoint.y) * t
            let y = linearY - sin(t * .pi) * arcLift
            return CGPoint(x: x, y: y)
        }

        var movingRight: Bool {
            endPoint.x >= startPoint.x
        }
    }

    struct SnowballArc {
        let start: CGPoint
        let end: CGPoint
        let arcHeight: CGFloat
        let duration: CGFloat
        var elapsed: CGFloat
        var spin: CGFloat

        var progress: CGFloat {
            duration > 0.001 ? max(0, min(1, elapsed / duration)) : 1
        }

        var currentPoint: CGPoint {
            let t = progress
            let x = start.x + (end.x - start.x) * t
            let linearY = start.y + (end.y - start.y) * t
            let y = linearY - sin(t * .pi) * arcHeight
            return CGPoint(x: x, y: y)
        }
    }

    // Publicly observable state
    private(set) var snowAccumulation: CGFloat = 0
    private(set) var treeOrnamentStage: Int = 0
    private(set) var starCelebrateTimer: CGFloat = 0
    private(set) var garlandPhase: CGFloat = 0
    private(set) var typingGlowBoost: CGFloat = 0
    private(set) var activeSkyTargetInCanvas: CGPoint? = nil
    private(set) var bulbSwing: [CGFloat]
    private(set) var lastSettled: Bool = false

    // Renderer-readable pools
    private(set) var snowflakes: [SnowflakeParticle] = []
    private(set) var snowBursts: [SnowBurstSpeck] = []
    private(set) var activeSkyEvent: SkyEvent? = nil
    private(set) var snowballs: [SnowballArc] = []

    // Interactive blind-box & desk keepsake state (v1.8.0-rc2)
    private(set) var giftPhase: InteractiveGiftPhase = .hidden
    private(set) var activeGiftPrize: ChristmasGiftPrize? = nil
    private(set) var giftPhaseElapsed: CGFloat = 0
    private(set) var giftWobblePhase: CGFloat = 0
    private(set) var giftBannerText: String? = nil
    private(set) var giftBannerTimer: CGFloat = 0
    private(set) var keepsakeBounceTimer: CGFloat = 0
    private(set) var isGiftNewDiscovery: Bool = false
    private(set) var giftConfetti: [GiftConfettiParticle] = []

    /// True when the festival stage currently has live motion that requires animation frames.
    /// In deep sleep (`lastSettled == true`), ambient snowfall, garland, unopened box wiggle,
    /// and resting keepsake stay completely frozen so idle CPU drops to 0% once any transient
    /// burst/banner/bounce settles.
    var hasActiveMotion: Bool {
        let settings = CatSettings.shared
        guard settings.effectiveChristmasActive else { return false }
        let hasTransientGiftFx =
            giftPhase == .unwrappedBurst
            || giftBannerTimer > 0
            || keepsakeBounceTimer > 0
            || !giftConfetti.isEmpty
        if lastSettled {
            return hasTransientGiftFx
        }
        let hasActiveGiftAnim =
            giftPhase == .waitingUnopened
            || giftPhase == .pouncedOnce
            || hasTransientGiftFx
        return settings.christmasSnow
            || !snowBursts.isEmpty
            || activeSkyEvent != nil
            || !snowballs.isEmpty
            || starCelebrateTimer > 0
            || hasActiveGiftAnim
    }

    // Internal timers & physics state
    private var bulbVel: [CGFloat]
    private var prevCursorInDeskSpace: CGPoint? = nil
    private var keysSinceOrnament: Int = 0
    private var idleSecondsSinceKey: CGFloat = 0
    private var nextSkyEventTimer: CGFloat = CGFloat.random(in: 65.0...115.0)
    private var autoGiftSpawnTimer: CGFloat = 1.6
    private var lastAwardedPrize: ChristmasGiftPrize? = nil
    private var lastCanvasWidth: CGFloat = 360.0
    private var lastKbOffsetX: CGFloat = 0.0

    /// Quantized animation bucket used by desk-layer caching to avoid redundant redraws
    /// when Christmas decor is disabled or the companion is deeply asleep.
    var deskAnimationBucket: Int {
        let settings = CatSettings.shared
        guard settings.effectiveChristmasActive, settings.christmasDeskDecor, !lastSettled else {
            return 0
        }
        return Int(garlandPhase * 8.0)
    }

    private init() {
        self.bulbSwing = [CGFloat](repeating: 0, count: Self.garlandBulbCount)
        self.bulbVel = [CGFloat](repeating: 0, count: Self.garlandBulbCount)
        self.snowflakes = Self.makeInitialSnowflakes(canvasWidth: 360.0)
    }

    private static func makeInitialSnowflakes(canvasWidth: CGFloat) -> [SnowflakeParticle] {
        var result: [SnowflakeParticle] = []
        result.reserveCapacity(snowflakeCount)
        for i in 0..<snowflakeCount {
            let layer: Int
            let size: CGFloat
            let vy: CGFloat
            let alpha: CGFloat
            if i < 6 {
                layer = 0
                size = 8.5 + CGFloat(i % 3) * 2.2
                vy = 11.0 + CGFloat(i % 4) * 2.4
                alpha = 0.34 + CGFloat(i % 3) * 0.06
            } else if i < 11 {
                layer = 1
                size = 6.5 + CGFloat(i % 3) * 1.6
                vy = 17.5 + CGFloat(i % 3) * 3.2
                alpha = 0.56 + CGFloat(i % 2) * 0.10
            } else {
                layer = 2
                size = 9.0 + CGFloat(i % 3) * 2.1
                vy = 22.0 + CGFloat(i % 4) * 3.8
                alpha = 0.72 + CGFloat(i % 2) * 0.14
            }
            let frac = (CGFloat(i) + 0.5) / CGFloat(snowflakeCount)
            let x = (frac * canvasWidth + CGFloat((i * 73) % 41)).truncatingRemainder(dividingBy: canvasWidth)
            let y = CGFloat((i * 59 + 17) % 310)
            result.append(SnowflakeParticle(
                x: x,
                y: y,
                vx: -4.0 + CGFloat(i % 5) * 2.0,
                vy: vy,
                size: size,
                alpha: alpha,
                swayPhase: CGFloat(i) * 1.17,
                swaySpeed: 0.9 + CGFloat(i % 4) * 0.32,
                swayAmp: 6.5 + CGFloat(layer) * 3.2,
                rotation: CGFloat(i) * 0.62,
                rotSpeed: (i % 2 == 0 ? 1.0 : -1.0) * (0.35 + CGFloat(i % 3) * 0.22),
                layer: layer
            ))
        }
        return result
    }

    /// Exact shared desk coordinate of garland bulb `index` (`0..<12`) along the 3-swag pine garland
    /// spanning `(103, 285) -> (286, 295)`.
    static func garlandBulbAnchor(index: Int) -> CGPoint {
        let clamped = max(0, min(garlandBulbCount - 1, index))
        let swagIndex = clamped / 4
        let localIdx = clamped % 4
        let startPt = CGPoint(x: 103.0, y: 285.0)
        let endPt = CGPoint(x: 286.0, y: 295.0)

        let swagT0 = CGFloat(swagIndex) / 3.0
        let swagT1 = CGFloat(swagIndex + 1) / 3.0
        let localU = (CGFloat(localIdx) + 0.5) / 4.0
        let globalT = swagT0 + (swagT1 - swagT0) * localU

        let baseX = startPt.x + (endPt.x - startPt.x) * globalT
        let baseY = startPt.y + (endPt.y - startPt.y) * globalT
        let sag = sin(localU * .pi) * 6.4
        return CGPoint(x: baseX, y: baseY + sag)
    }

    func step(
        dt rawDt: CGFloat,
        isDuo: Bool,
        duoSpacing: CGFloat,
        isDeeplySettled: Bool,
        cursorInDeskSpace: CGPoint?
    ) {
        let settings = CatSettings.shared
        guard settings.effectiveChristmasActive else {
            resetAllEphemeralState()
            return
        }

        lastSettled = isDeeplySettled
        let canvasWidth: CGFloat = isDuo ? (368.0 + duoSpacing) : 360.0
        lastCanvasWidth = canvasWidth
        lastKbOffsetX = isDuo ? (4.0 + duoSpacing * 0.5) : 0.0

        let dt = max(0.0, min(rawDt, 1.0 / 20.0))

        // Freeze all ambient festival animations (snow, garland, unopened wiggle, resting keepsake)
        // cleanly in deep sleep so idle CPU stays 0% once any transient unwrap burst/banner finishes.
        if isDeeplySettled {
            prevCursorInDeskSpace = cursorInDeskSpace
            stepTransientGiftEffects(dt: dt)
            return
        }

        // 1. Garland twinkle phase, typing glow boost, and star celebration timer
        garlandPhase += dt * 1.45
        if garlandPhase > 10_000 {
            garlandPhase = garlandPhase.truncatingRemainder(dividingBy: 2.0 * .pi)
        }
        typingGlowBoost = max(0, typingGlowBoost - dt * 1.45)
        if starCelebrateTimer > 0 {
            starCelebrateTimer = max(0, starCelebrateTimer - dt)
        }

        // 2. Gentle keyboard frost accumulation while awake & idle (+0.022/s)
        idleSecondsSinceKey += dt
        if idleSecondsSinceKey > 1.2 && settings.christmasDeskDecor {
            snowAccumulation = min(1.0, snowAccumulation + 0.022 * dt)
        }

        // 3. 12-bulb garland pendulum spring + pointer hover brush
        if let cur = cursorInDeskSpace, settings.christmasDeskDecor {
            let dxCursor: CGFloat
            if let prev = prevCursorInDeskSpace {
                dxCursor = max(-18.0, min(18.0, cur.x - prev.x))
            } else {
                dxCursor = 0
            }
            for i in 0..<Self.garlandBulbCount {
                let anchor = Self.garlandBulbAnchor(index: i)
                let dist = hypot(cur.x - anchor.x, cur.y - (anchor.y + 4.5))
                if dist < 13.5 {
                    let proximity = 1.0 - dist / 13.5
                    let kick = abs(dxCursor) > 0.35
                        ? (dxCursor * 0.16 * proximity)
                        : ((cur.x >= anchor.x ? -1.0 : 1.0) * 0.45 * proximity)
                    bulbVel[i] = max(-5.5, min(5.5, bulbVel[i] + kick))
                }
            }
        }
        prevCursorInDeskSpace = cursorInDeskSpace

        for i in 0..<Self.garlandBulbCount {
            if abs(bulbSwing[i]) > 0.0005 || abs(bulbVel[i]) > 0.001 {
                let acc = -44.0 * bulbSwing[i] - 5.4 * bulbVel[i]
                bulbVel[i] += acc * dt
                bulbSwing[i] += bulbVel[i] * dt
                bulbSwing[i] = max(-0.62, min(0.62, bulbSwing[i]))
                if abs(bulbSwing[i]) < 0.0005 && abs(bulbVel[i]) < 0.001 {
                    bulbSwing[i] = 0
                    bulbVel[i] = 0
                }
            }
        }

        // 4. Pooled 16 warm-lit & crystal snowflakes
        if settings.christmasSnow {
            let wrapWidth = max(360.0, canvasWidth)
            let wind = sin(garlandPhase * 0.35) * 4.5
            for i in snowflakes.indices {
                snowflakes[i].swayPhase += snowflakes[i].swaySpeed * dt
                snowflakes[i].rotation += snowflakes[i].rotSpeed * dt
                let swayVx = cos(snowflakes[i].swayPhase) * snowflakes[i].swayAmp
                snowflakes[i].x += (snowflakes[i].vx + wind + swayVx * 0.45) * dt
                snowflakes[i].y += snowflakes[i].vy * dt

                if snowflakes[i].y > 328.0 {
                    snowflakes[i].y = -10.0 - CGFloat(i % 4) * 4.0
                    snowflakes[i].x = CGFloat.random(in: 8.0...(wrapWidth - 8.0))
                }
                if snowflakes[i].x < -14.0 {
                    snowflakes[i].x = wrapWidth + 10.0
                } else if snowflakes[i].x > wrapWidth + 14.0 {
                    snowflakes[i].x = -10.0
                }
            }
        }

        // 5. Shake-off & snowball impact snow burst specks
        if !snowBursts.isEmpty {
            for i in snowBursts.indices {
                snowBursts[i].age += dt
                snowBursts[i].x += snowBursts[i].vx * dt
                snowBursts[i].y += snowBursts[i].vy * dt
                snowBursts[i].vx *= (1.0 - min(0.5, dt * 1.8))
                snowBursts[i].vy += 42.0 * dt
            }
            snowBursts.removeAll { $0.age >= $0.lifetime }
        }

        // 6. Sky events: periodic shooting star (65...115s) or Dec 24-25 golden sleigh flyby
        if var event = activeSkyEvent {
            event.elapsed += dt
            if event.elapsed >= event.duration {
                activeSkyEvent = nil
                activeSkyTargetInCanvas = nil
                nextSkyEventTimer = CGFloat.random(in: 65.0...115.0)
            } else {
                activeSkyEvent = event
                activeSkyTargetInCanvas = event.currentPoint
            }
        } else {
            activeSkyTargetInCanvas = nil
            nextSkyEventTimer -= dt
            if nextSkyEventTimer <= 0 {
                if settings.cachedIsChristmasEveOrDay && Double.random(in: 0..<1) < 0.55 {
                    launchSkyEvent(.sleigh, canvasWidth: canvasWidth)
                } else {
                    launchSkyEvent(.shootingStar, canvasWidth: canvasWidth)
                }
            }
        }

        // 7. Duo snowball arcs + impact burst puffs
        if !snowballs.isEmpty {
            var impacts: [CGPoint] = []
            for i in snowballs.indices {
                snowballs[i].elapsed += dt
                snowballs[i].spin += dt * 9.5
                if snowballs[i].elapsed >= snowballs[i].duration {
                    impacts.append(snowballs[i].end)
                }
            }
            snowballs.removeAll { $0.elapsed >= $0.duration }
            for pt in impacts {
                spawnBurstCluster(at: pt, count: 10, warmTint: false, speedRange: 26...68)
            }
        }

        // 8. Spontaneous blind-box arrival + wobble + unwrap burst / banner / bounce / confetti
        if giftPhase == .hidden {
            autoGiftSpawnTimer -= dt
            if autoGiftSpawnTimer <= 0 {
                spawnInteractiveGift(settings: settings)
            }
        } else {
            giftPhaseElapsed += dt
            if giftPhase == .waitingUnopened || giftPhase == .pouncedOnce {
                giftWobblePhase += dt * (giftPhase == .pouncedOnce ? 8.2 : 3.2)
                if giftWobblePhase > 10_000 {
                    giftWobblePhase = giftWobblePhase.truncatingRemainder(dividingBy: 2.0 * .pi)
                }
            }
        }
        stepTransientGiftEffects(dt: dt)
    }

    private func stepTransientGiftEffects(dt: CGFloat) {
        if giftPhase == .unwrappedBurst {
            if lastSettled {
                giftPhaseElapsed += dt
            }
            if giftPhaseElapsed >= 1.40 {
                giftPhase = .keepsakeResting
                giftPhaseElapsed = 0
            }
        }
        if giftBannerTimer > 0 {
            giftBannerTimer = max(0, giftBannerTimer - dt)
            if giftBannerTimer == 0 {
                giftBannerText = nil
            }
        }
        if keepsakeBounceTimer > 0 {
            keepsakeBounceTimer = max(0, keepsakeBounceTimer - dt)
        }
        if !giftConfetti.isEmpty {
            for i in giftConfetti.indices {
                giftConfetti[i].age += dt
                giftConfetti[i].x += giftConfetti[i].vx * dt
                giftConfetti[i].y += giftConfetti[i].vy * dt
                giftConfetti[i].vx *= (1.0 - min(0.5, dt * 1.85))
                giftConfetti[i].vy += 128.0 * dt
                giftConfetti[i].rotation += giftConfetti[i].rotSpeed * dt
            }
            giftConfetti.removeAll { $0.age >= $0.lifetime }
        }
    }

    func recordKeyPress() {
        let settings = CatSettings.shared
        guard settings.effectiveChristmasActive else { return }

        idleSecondsSinceKey = 0
        typingGlowBoost = min(1.0, typingGlowBoost + 0.34)

        // Subtle garland shimmer kick on a random bulb while typing
        let bulbIdx = Int.random(in: 0..<Self.garlandBulbCount)
        bulbVel[bulbIdx] = max(-3.5, min(3.5, bulbVel[bulbIdx] + CGFloat.random(in: -0.85...0.85)))

        // Gently shake accumulated keyboard frost off on keystrokes
        if snowAccumulation > 0.08 {
            let previous = snowAccumulation
            snowAccumulation = max(0, snowAccumulation - 0.14)
            if previous > 0.16 {
                let t = CGFloat.random(in: 0.08...0.92)
                let kbPt = CGPoint(
                    x: lastKbOffsetX + 109.0 + (281.0 - 109.0) * t,
                    y: 238.0 + (247.0 - 238.0) * t
                )
                spawnBurstCluster(at: kbPt, count: 3, warmTint: false, speedRange: 14...36)
            }
        }

        // Grow mini tree ornaments every 120 keystrokes; celebrate at 5 and wrap cleanly to 1
        if settings.christmasDeskDecor {
            keysSinceOrnament += 1
            if keysSinceOrnament >= Self.keysPerOrnament {
                keysSinceOrnament = 0
                if treeOrnamentStage >= 5 {
                    treeOrnamentStage = 1
                } else {
                    treeOrnamentStage += 1
                }
                if treeOrnamentStage == 5 {
                    starCelebrateTimer = 2.8
                    KeySoundEngine.shared.playHolidayChime(.treeStar)
                }
            }
        }
    }

    func recordCatShake(at worldPoint: CGPoint) {
        guard CatSettings.shared.effectiveChristmasActive else { return }
        snowAccumulation = max(0, snowAccumulation - 0.45)
        spawnBurstCluster(at: worldPoint, count: 12, warmTint: true, speedRange: 24...72)
    }

    func spawnDuoSnowball(from start: CGPoint, to end: CGPoint, duration: CGFloat) {
        guard CatSettings.shared.effectiveChristmasActive else { return }
        let safeDuration = max(0.25, duration)
        let dist = hypot(end.x - start.x, end.y - start.y)
        let arcHeight = max(22.0, min(54.0, dist * 0.28))
        if snowballs.count >= Self.maxSnowballs {
            snowballs.removeFirst()
        }
        snowballs.append(SnowballArc(
            start: start,
            end: end,
            arcHeight: arcHeight,
            duration: safeDuration,
            elapsed: 0,
            spin: 0
        ))
    }

    func triggerSleighFlybyIfFestive(force: Bool = false) {
        let settings = CatSettings.shared
        guard settings.effectiveChristmasActive else { return }
        guard force || settings.cachedIsChristmasEveOrDay else { return }
        launchSkyEvent(.sleigh, canvasWidth: lastCanvasWidth)
    }

    func spawnInteractiveGift(settings: CatSettings = .shared) {
        guard settings.effectiveChristmasActive else { return }
        giftPhase = .waitingUnopened
        activeGiftPrize = nil
        giftPhaseElapsed = 0
        giftWobblePhase = 0
        giftBannerText = nil
        giftBannerTimer = 0
        keepsakeBounceTimer = 0
        isGiftNewDiscovery = false
        autoGiftSpawnTimer = 1.6
        giftConfetti.removeAll()
    }

    @discardableResult
    func handleGiftOrKeepsakeClick(settings: CatSettings = .shared) -> GiftClickOutcome {
        guard settings.effectiveChristmasActive else { return .none }
        switch giftPhase {
        case .hidden:
            return .none
        case .waitingUnopened:
            giftPhase = .pouncedOnce
            giftPhaseElapsed = 0
            giftWobblePhase = 0
            spawnMiniGiftSparks(count: 8, isRare: false)
            return .pounced
        case .pouncedOnce:
            let prize = rollInteractiveGiftPrize(unlocked: settings.unlockedGiftPrizes)
            let isNew = settings.unlockGiftPrize(prize)
            lastAwardedPrize = prize
            activeGiftPrize = prize
            isGiftNewDiscovery = isNew
            giftPhase = .unwrappedBurst
            giftPhaseElapsed = 0
            giftBannerText = formattedPrizeBanner(prize: prize, isNew: isNew)
            giftBannerTimer = 3.2
            keepsakeBounceTimer = 0.65
            spawnGiftConfetti(isRare: prize.isSecretRare)
            return .unwrapped(prize, isNew: isNew)
        case .unwrappedBurst:
            guard let prize = activeGiftPrize else { return .none }
            keepsakeBounceTimer = 0.65
            spawnMiniGiftSparks(count: 8, isRare: prize.isSecretRare)
            return .keepsakeTapped(prize)
        case .keepsakeResting:
            guard let prize = activeGiftPrize else { return .none }
            keepsakeBounceTimer = 0.65
            giftBannerText = prize.isSecretRare
                ? "🌟 \(L10n.christmasSecretRareLabel) · \(prize.localizedName)"
                : "✨ \(prize.localizedName)"
            giftBannerTimer = 2.0
            spawnMiniGiftSparks(count: 10, isRare: prize.isSecretRare)
            return .keepsakeTapped(prize)
        }
    }

    private func formattedPrizeBanner(prize: ChristmasGiftPrize, isNew: Bool) -> String {
        if prize.isSecretRare {
            return "🌟 \(L10n.christmasSecretRareLabel) · \(prize.localizedName)!"
        }
        if isNew {
            return "✨ \(L10n.christmasGiftNewBadge) · \(prize.localizedName)"
        }
        return "🎁 \(prize.localizedName) · \(L10n.christmasGiftDuplicateBadge)"
    }

    /// Prominent, unobstructed right-front desk anchor (bottom-center of box / keepsake),
    /// cleanly right of the keyboard (`x <= 286`), below the hot cocoa mug (`baseY = 232`),
    /// and completely clear of the trackpad, mini tree, left paw, and cat faces in Solo & Duo.
    func giftAnchorPoint(in stageRect: CGRect, isDuo: Bool) -> CGPoint {
        let kbOffsetX: CGFloat = isDuo ? max(0, (stageRect.width - 360.0) * 0.5) : 0.0
        let preferredX = stageRect.minX + kbOffsetX + 318.0
        let clampedX = max(stageRect.minX + 38.0, min(stageRect.maxX - 30.0, preferredX))
        let clampedY = max(stageRect.minY + 56.0, min(stageRect.maxY - 5.0, stageRect.minY + 313.0))
        return CGPoint(x: clampedX, y: clampedY)
    }

    func hitTestInteractiveGiftOrKeepsake(at localPoint: CGPoint, stageRect: CGRect, isDuo: Bool) -> Bool {
        guard CatSettings.shared.effectiveChristmasActive, giftPhase != .hidden else { return false }
        let anchor = giftAnchorPoint(in: stageRect, isDuo: isDuo)
        let dx = localPoint.x - anchor.x
        let dy = localPoint.y - anchor.y
        return dx >= -23.0 && dx <= 27.0 && dy >= -46.0 && dy <= 6.0
    }

    /// Smart pity draw across all 6 keepsakes:
    /// - While collection is incomplete (`< 6/6`), ALWAYS awards an uncollected keepsake
    ///   (small 15% early chance for Secret Rare `.goldenLuckyCat`, guaranteed by box 6 -> 6 boxes = 6/6!).
    /// - Once all 6 are unlocked, draws randomly across all 6 without immediately repeating the previous prize.
    private func rollInteractiveGiftPrize(unlocked: Set<Int>) -> ChristmasGiftPrize {
        let all = ChristmasGiftPrize.allCases
        let uncollected = all.filter { !unlocked.contains($0.rawValue) }
        if !uncollected.isEmpty {
            let uncollectedRegular = uncollected.filter { !$0.isSecretRare }
            if uncollectedRegular.isEmpty {
                return .goldenLuckyCat
            }
            if !unlocked.contains(ChristmasGiftPrize.goldenLuckyCat.rawValue),
               Double.random(in: 0..<1) < 0.15 {
                return .goldenLuckyCat
            }
            return uncollectedRegular.randomElement() ?? uncollected[0]
        }

        let nonRepeat = all.filter { $0 != lastAwardedPrize }
        return nonRepeat.randomElement() ?? all.randomElement() ?? .tunaCan
    }

    private func spawnGiftConfetti(isRare: Bool) {
        giftConfetti.removeAll()
        let count = isRare ? 28 : 24
        giftConfetti.reserveCapacity(count)
        for i in 0..<count {
            let angle = CGFloat.random(in: (-CGFloat.pi * 0.94)...(-CGFloat.pi * 0.06))
            let speed = CGFloat.random(in: 62.0...148.0)
            giftConfetti.append(GiftConfettiParticle(
                x: CGFloat.random(in: -8.0...8.0),
                y: CGFloat.random(in: -24.0...(-10.0)),
                vx: cos(angle) * speed,
                vy: sin(angle) * speed - 26.0,
                size: CGFloat.random(in: 3.2...5.8),
                rotation: CGFloat.random(in: 0...(2.0 * .pi)),
                rotSpeed: CGFloat.random(in: -8.5...8.5),
                age: 0,
                lifetime: CGFloat.random(in: 0.95...1.42),
                colorIndex: isRare && (i % 3 == 0) ? 1 : (i % 5)
            ))
        }
    }

    private func spawnMiniGiftSparks(count: Int, isRare: Bool) {
        let maxTotal = 36
        for i in 0..<count {
            if giftConfetti.count >= maxTotal {
                giftConfetti.removeFirst()
            }
            let angle = CGFloat.random(in: (-CGFloat.pi * 0.95)...(-CGFloat.pi * 0.05))
            let speed = CGFloat.random(in: 36.0...84.0)
            giftConfetti.append(GiftConfettiParticle(
                x: CGFloat.random(in: -9.0...9.0),
                y: CGFloat.random(in: -30.0...(-18.0)),
                vx: cos(angle) * speed,
                vy: sin(angle) * speed - 12.0,
                size: CGFloat.random(in: 2.6...4.4),
                rotation: CGFloat.random(in: 0...(2.0 * .pi)),
                rotSpeed: CGFloat.random(in: -6.0...6.0),
                age: 0,
                lifetime: CGFloat.random(in: 0.45...0.78),
                colorIndex: isRare ? 1 : ((i % 2 == 0) ? 1 : 4)
            ))
        }
    }

    func resetAllEphemeralState() {
        snowAccumulation = 0
        starCelebrateTimer = 0
        typingGlowBoost = 0
        activeSkyEvent = nil
        activeSkyTargetInCanvas = nil
        snowBursts.removeAll()
        snowballs.removeAll()
        prevCursorInDeskSpace = nil
        idleSecondsSinceKey = 0
        lastSettled = false
        autoGiftSpawnTimer = 1.6
        giftPhase = .hidden
        activeGiftPrize = nil
        giftPhaseElapsed = 0
        giftWobblePhase = 0
        giftBannerText = nil
        giftBannerTimer = 0
        keepsakeBounceTimer = 0
        isGiftNewDiscovery = false
        giftConfetti.removeAll()
        for i in 0..<Self.garlandBulbCount {
            bulbSwing[i] = 0
            bulbVel[i] = 0
        }
    }

    func hasVisibleOverlay(isDeeplySettled: Bool) -> Bool {
        let settings = CatSettings.shared
        guard settings.effectiveChristmasActive else { return false }
        // Keep unopened blind box & resting desk keepsake visibly resting on desk even in deep sleep.
        if giftPhase != .hidden {
            return true
        }
        guard !isDeeplySettled else { return false }
        return settings.christmasSnow
            || !snowBursts.isEmpty
            || activeSkyEvent != nil
            || !snowballs.isEmpty
            || !giftConfetti.isEmpty
            || giftBannerTimer > 0
    }

    private func launchSkyEvent(_ kind: SkyEventKind, canvasWidth: CGFloat) {
        let w = max(360.0, canvasWidth)
        let leftToRight = Bool.random()
        let yStart: CGFloat
        let yEnd: CGFloat
        let arcLift: CGFloat
        let duration: CGFloat

        switch kind {
        case .shootingStar:
            yStart = CGFloat.random(in: 28.0...52.0)
            yEnd = CGFloat.random(in: 44.0...68.0)
            arcLift = 8.0
            duration = 1.65
        case .sleigh:
            yStart = CGFloat.random(in: 42.0...58.0)
            yEnd = CGFloat.random(in: 34.0...50.0)
            arcLift = 12.0
            duration = 5.4
        }

        let startPt = CGPoint(x: leftToRight ? -26.0 : (w + 26.0), y: yStart)
        let endPt = CGPoint(x: leftToRight ? (w + 26.0) : -26.0, y: yEnd)
        let event = SkyEvent(
            kind: kind,
            startPoint: startPt,
            endPoint: endPt,
            arcLift: arcLift,
            duration: duration,
            elapsed: 0
        )
        activeSkyEvent = event
        activeSkyTargetInCanvas = event.currentPoint
    }

    private func spawnBurstCluster(
        at point: CGPoint,
        count: Int,
        warmTint: Bool,
        speedRange: ClosedRange<CGFloat>
    ) {
        for _ in 0..<count {
            let angle = CGFloat.random(in: 0...(2.0 * .pi))
            let speed = CGFloat.random(in: speedRange)
            let speck = SnowBurstSpeck(
                x: point.x + CGFloat.random(in: -5.0...5.0),
                y: point.y + CGFloat.random(in: -4.0...4.0),
                vx: cos(angle) * speed,
                vy: sin(angle) * speed - 18.0,
                size: CGFloat.random(in: 2.0...4.2),
                age: 0,
                lifetime: CGFloat.random(in: 0.45...0.85),
                warmTint: warmTint && Bool.random()
            )
            if snowBursts.count >= Self.maxBurstSpecks {
                snowBursts.removeFirst()
            }
            snowBursts.append(speck)
        }
    }
}

// MARK: - Pure CoreGraphics Festival Renderer

/// Pure CoreGraphics renderer + cached tiny `CGImage` snow sprites for Christmas festival visuals.
enum ChristmasStageRenderer {
    private static let rgbSpace = CGColorSpaceCreateDeviceRGB()

    // Cached 32x32 soft warm-halo bokeh sprite (created once on first use)
    private static let warmHaloSprite: CGImage? = {
        let size = 32
        let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
        guard let ctx = CGContext(
            data: nil,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: size * 4,
            space: rgbSpace,
            bitmapInfo: bitmapInfo
        ) else { return nil }
        let center = CGPoint(x: 16, y: 16)
        let colors = [
            CGColor(colorSpace: rgbSpace, components: [1.00, 0.99, 0.93, 0.98])!,
            CGColor(colorSpace: rgbSpace, components: [1.00, 0.93, 0.76, 0.62])!,
            CGColor(colorSpace: rgbSpace, components: [1.00, 0.86, 0.58, 0.16])!,
            CGColor(colorSpace: rgbSpace, components: [1.00, 0.82, 0.50, 0.00])!
        ] as CFArray
        let locs: [CGFloat] = [0.0, 0.34, 0.68, 1.0]
        if let grad = CGGradient(colorsSpace: rgbSpace, colors: colors, locations: locs) {
            ctx.drawRadialGradient(
                grad,
                startCenter: center,
                startRadius: 0.5,
                endCenter: center,
                endRadius: 15.5,
                options: [.drawsBeforeStartLocation]
            )
        }
        return ctx.makeImage()
    }()

    // Cached 48x48 crisp 6-arm double-chevron crystal snowflake sprite (created once on first use)
    private static let crystalFlakeSprite: CGImage? = {
        let size = 48
        let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
        guard let ctx = CGContext(
            data: nil,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: size * 4,
            space: rgbSpace,
            bitmapInfo: bitmapInfo
        ) else { return nil }
        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)
        let c = CGPoint(x: 24, y: 24)

        // Subtle icy halo behind crystal arms
        let haloColors = [
            CGColor(colorSpace: rgbSpace, components: [0.95, 0.98, 1.00, 0.52])!,
            CGColor(colorSpace: rgbSpace, components: [0.80, 0.92, 1.00, 0.00])!
        ] as CFArray
        if let grad = CGGradient(colorsSpace: rgbSpace, colors: haloColors, locations: [0.0, 1.0]) {
            ctx.drawRadialGradient(grad, startCenter: c, startRadius: 1.0, endCenter: c, endRadius: 21.0, options: [])
        }

        ctx.translateBy(x: c.x, y: c.y)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.setStrokeColor(red: 0.97, green: 0.99, blue: 1.0, alpha: 0.96)
        ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.98)

        for arm in 0..<6 {
            ctx.saveGState()
            ctx.rotate(by: CGFloat(arm) * (.pi / 3.0))

            // Main crystal spine
            ctx.setLineWidth(2.1)
            ctx.move(to: .zero)
            ctx.addLine(to: CGPoint(x: 0, y: -18.5))
            ctx.strokePath()

            // Outer chevron pair
            ctx.setLineWidth(1.55)
            ctx.move(to: CGPoint(x: -5.0, y: -15.5))
            ctx.addLine(to: CGPoint(x: 0, y: -11.5))
            ctx.addLine(to: CGPoint(x: 5.0, y: -15.5))
            ctx.strokePath()

            // Inner chevron pair
            ctx.setLineWidth(1.45)
            ctx.move(to: CGPoint(x: -4.2, y: -9.8))
            ctx.addLine(to: CGPoint(x: 0, y: -6.2))
            ctx.addLine(to: CGPoint(x: 4.2, y: -9.8))
            ctx.strokePath()

            ctx.restoreGState()
        }

        // Tiny hexagonal center jewel
        ctx.fillEllipse(in: CGRect(x: -2.4, y: -2.4, width: 4.8, height: 4.8))
        return ctx.makeImage()
    }()

    // MARK: - 1. Desk Festive Props (Shared Desk Coordinates)

    static func drawDeskFestiveProps(
        in ctx: CGContext,
        controller: ChristmasStageController,
        physics: CatPhysics,
        isDuo: Bool
    ) {
        let settings = CatSettings.shared
        guard settings.effectiveChristmasActive, settings.christmasDeskDecor else { return }
        _ = physics
        _ = isDuo

        ctx.saveGState()
        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        drawMiniChristmasTree(in: ctx, controller: controller)
        drawHotCocoaMug(in: ctx, controller: controller)
        drawKeyboardSnowFrosting(in: ctx, accumulation: controller.snowAccumulation)
        drawKeyboardGarland(in: ctx, controller: controller)

        ctx.restoreGState()
    }

    private static func drawMiniChristmasTree(in ctx: CGContext, controller: ChristmasStageController) {
        let baseX: CGFloat = 31.0
        let baseY: CGFloat = 268.0

        ctx.saveGState()

        // Desk contact shadow
        ctx.setFillColor(red: 0, green: 0, blue: 0, alpha: 0.20)
        ctx.fillEllipse(in: CGRect(x: baseX - 16.5, y: baseY - 1.5, width: 33.0, height: 7.0))

        // Warm terracotta/cedar pot
        let potPath = CGMutablePath()
        potPath.move(to: CGPoint(x: baseX - 5.5, y: baseY - 5.5))
        potPath.addLine(to: CGPoint(x: baseX + 5.5, y: baseY - 5.5))
        potPath.addLine(to: CGPoint(x: baseX + 4.2, y: baseY + 1.8))
        potPath.addLine(to: CGPoint(x: baseX - 4.2, y: baseY + 1.8))
        potPath.closeSubpath()
        ctx.setFillColor(red: 0.62, green: 0.23, blue: 0.16, alpha: 1.0)
        ctx.addPath(potPath)
        ctx.fillPath()

        // Pot gold rim band
        ctx.setFillColor(red: 0.94, green: 0.76, blue: 0.30, alpha: 1.0)
        ctx.fill(CGRect(x: baseX - 6.0, y: baseY - 6.2, width: 12.0, height: 2.0))

        // 3 scalloped pine tiers (bottom to top, total height ~48pt: y 220..270)
        let tiers: [(topY: CGFloat, botY: CGFloat, halfW: CGFloat)] = [
            (244.0, 263.5, 15.2),
            (233.0, 251.5, 12.2),
            (223.5, 240.0, 8.8)
        ]
        for tier in tiers {
            let bough = CGMutablePath()
            bough.move(to: CGPoint(x: baseX, y: tier.topY))
            bough.addQuadCurve(
                to: CGPoint(x: baseX + tier.halfW, y: tier.botY - 1.8),
                control: CGPoint(x: baseX + tier.halfW * 0.66, y: (tier.topY + tier.botY) * 0.52)
            )
            // 3 soft pine scallops along bottom edge
            let steps = 3
            for s in 0..<steps {
                let u0 = CGFloat(s) / CGFloat(steps)
                let u1 = CGFloat(s + 1) / CGFloat(steps)
                let x1 = baseX + tier.halfW - u1 * tier.halfW * 2.0
                let xm = baseX + tier.halfW - (u0 + u1) * 0.5 * tier.halfW * 2.0
                bough.addQuadCurve(
                    to: CGPoint(x: x1, y: tier.botY - 1.8),
                    control: CGPoint(x: xm, y: tier.botY + 1.8)
                )
            }
            bough.addQuadCurve(
                to: CGPoint(x: baseX, y: tier.topY),
                control: CGPoint(x: baseX - tier.halfW * 0.66, y: (tier.topY + tier.botY) * 0.52)
            )
            bough.closeSubpath()

            // Deep spruce vertical gradient fill
            ctx.saveGState()
            ctx.addPath(bough)
            ctx.clip()
            let pineColors = [
                CGColor(colorSpace: rgbSpace, components: [0.16, 0.45, 0.27, 1.0])!,
                CGColor(colorSpace: rgbSpace, components: [0.07, 0.26, 0.15, 1.0])!
            ] as CFArray
            if let grad = CGGradient(colorsSpace: rgbSpace, colors: pineColors, locations: [0.0, 1.0]) {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: baseX, y: tier.topY),
                    end: CGPoint(x: baseX, y: tier.botY + 2.0),
                    options: []
                )
            }
            ctx.restoreGState()

            // Crisp spruce edge outline
            ctx.setStrokeColor(red: 0.05, green: 0.17, blue: 0.10, alpha: 0.85)
            ctx.setLineWidth(0.95)
            ctx.addPath(bough)
            ctx.strokePath()

            // Delicate snow-dusted frosting along bottom scalloped tips
            ctx.setStrokeColor(red: 0.96, green: 0.98, blue: 1.0, alpha: 0.90)
            ctx.setLineWidth(1.75)
            ctx.move(to: CGPoint(x: baseX - tier.halfW * 0.86, y: tier.botY - 1.5))
            ctx.addQuadCurve(
                to: CGPoint(x: baseX, y: tier.botY - 0.5),
                control: CGPoint(x: baseX - tier.halfW * 0.42, y: tier.botY + 1.3)
            )
            ctx.addQuadCurve(
                to: CGPoint(x: baseX + tier.halfW * 0.86, y: tier.botY - 1.5),
                control: CGPoint(x: baseX + tier.halfW * 0.42, y: tier.botY + 1.3)
            )
            ctx.strokePath()
        }

        // Warm gold tinsel swoops across the tree
        ctx.setStrokeColor(red: 0.98, green: 0.84, blue: 0.38, alpha: 0.72)
        ctx.setLineWidth(1.0)
        ctx.move(to: CGPoint(x: baseX - 6.2, y: 235.5))
        ctx.addQuadCurve(to: CGPoint(x: baseX + 8.8, y: 242.0), control: CGPoint(x: baseX + 0.5, y: 242.5))
        ctx.move(to: CGPoint(x: baseX - 10.5, y: 248.5))
        ctx.addQuadCurve(to: CGPoint(x: baseX + 12.2, y: 256.5), control: CGPoint(x: baseX + 0.8, y: 256.8))
        ctx.strokePath()

        // 0...5 colorful glass ornaments unlocked by typing milestones
        let ornamentSpecs: [(x: CGFloat, y: CGFloat, r: CGFloat, g: CGFloat, b: CGFloat)] = [
            (baseX - 5.2, 256.0, 0.92, 0.22, 0.28), // Ruby
            (baseX + 6.4, 254.0, 0.99, 0.80, 0.26), // Warm Gold
            (baseX + 1.2, 245.5, 0.36, 0.78, 0.99), // Ice Blue
            (baseX - 5.8, 244.0, 0.98, 0.52, 0.64), // Rose Gold
            (baseX + 3.4, 234.5, 0.28, 0.86, 0.50)  // Emerald
        ]
        let visibleOrnaments = max(0, min(ornamentSpecs.count, controller.treeOrnamentStage))
        for i in 0..<visibleOrnaments {
            let o = ornamentSpecs[i]
            let r: CGFloat = 2.35
            ctx.setFillColor(red: o.r, green: o.g, blue: o.b, alpha: 0.98)
            ctx.fillEllipse(in: CGRect(x: o.x - r, y: o.y - r, width: r * 2.0, height: r * 2.0))
            ctx.setFillColor(red: 1, green: 1, blue: 1, alpha: 0.82)
            ctx.fillEllipse(in: CGRect(x: o.x - 1.1, y: o.y - 1.3, width: 1.2, height: 1.2))
        }

        // Two tiny gift boxes tucked safely under the tree (x <= 45.5, clear of trackpad x >= 52.5)
        drawMiniUnderTreeBox(
            in: ctx,
            rect: CGRect(x: baseX - 13.5, y: baseY - 4.2, width: 7.4, height: 6.2),
            boxColor: (0.82, 0.16, 0.22),
            ribbonColor: (0.98, 0.84, 0.34)
        )
        drawMiniUnderTreeBox(
            in: ctx,
            rect: CGRect(x: baseX + 6.2, y: baseY - 3.6, width: 7.0, height: 5.6),
            boxColor: (0.18, 0.54, 0.36),
            ribbonColor: (0.98, 0.94, 0.84)
        )

        // Pulsing golden top star at (31, 222) + celebration sparkle rays
        let starCenter = CGPoint(x: baseX, y: 222.0)
        let celebrate = min(1.0, controller.starCelebrateTimer / 0.8)
        let pulse: CGFloat = controller.lastSettled ? 0.6 : (0.65 + 0.35 * sin(controller.garlandPhase * 2.4))
        let glowRadius: CGFloat = 8.5 + pulse * 3.5 + celebrate * 9.0
        drawSoftGlow(
            in: ctx,
            center: starCenter,
            radius: glowRadius,
            r: 1.0,
            g: 0.88,
            b: 0.36,
            alpha: 0.42 + pulse * 0.18 + celebrate * 0.32
        )

        if controller.starCelebrateTimer > 0.01 {
            ctx.saveGState()
            ctx.translateBy(x: starCenter.x, y: starCenter.y)
            ctx.rotate(by: controller.garlandPhase * 1.8)
            ctx.setStrokeColor(red: 1.0, green: 0.94, blue: 0.62, alpha: 0.85 * celebrate)
            ctx.setLineWidth(1.2)
            for ray in 0..<8 {
                let a = CGFloat(ray) * (.pi / 4.0)
                let inner: CGFloat = 5.5
                let outer: CGFloat = (ray % 2 == 0) ? (11.5 + celebrate * 3.5) : 8.5
                ctx.move(to: CGPoint(x: cos(a) * inner, y: sin(a) * inner))
                ctx.addLine(to: CGPoint(x: cos(a) * outer, y: sin(a) * outer))
            }
            ctx.strokePath()
            ctx.restoreGState()
        }

        drawFivePointStar(
            in: ctx,
            center: starCenter,
            outerRadius: 4.8 + celebrate * 1.1,
            innerRadius: 2.1 + celebrate * 0.45,
            fill: (1.0, 0.86, 0.28, 1.0),
            stroke: (0.78, 0.52, 0.08, 0.90)
        )

        ctx.restoreGState()
    }

    private static func drawMiniUnderTreeBox(
        in ctx: CGContext,
        rect: CGRect,
        boxColor: (CGFloat, CGFloat, CGFloat),
        ribbonColor: (CGFloat, CGFloat, CGFloat)
    ) {
        let path = CGPath(roundedRect: rect, cornerWidth: 1.2, cornerHeight: 1.2, transform: nil)
        ctx.setFillColor(red: boxColor.0, green: boxColor.1, blue: boxColor.2, alpha: 1.0)
        ctx.addPath(path)
        ctx.fillPath()
        ctx.setFillColor(red: ribbonColor.0, green: ribbonColor.1, blue: ribbonColor.2, alpha: 0.96)
        ctx.fill(CGRect(x: rect.midX - 0.75, y: rect.minY, width: 1.5, height: rect.height))
        ctx.fill(CGRect(x: rect.minX, y: rect.midY - 0.65, width: rect.width, height: 1.3))
        ctx.setStrokeColor(red: 0.08, green: 0.06, blue: 0.06, alpha: 0.45)
        ctx.setLineWidth(0.7)
        ctx.addPath(path)
        ctx.strokePath()
    }

    private static func drawHotCocoaMug(in ctx: CGContext, controller: ChristmasStageController) {
        let cx: CGFloat = 334.0
        let baseY: CGFloat = 232.0
        let mugRect = CGRect(x: cx - 11.5, y: baseY - 21.5, width: 23.0, height: 22.0)

        ctx.saveGState()

        // Desk contact shadow
        ctx.setFillColor(red: 0, green: 0, blue: 0, alpha: 0.22)
        ctx.fillEllipse(in: CGRect(x: cx - 13.0, y: baseY - 2.0, width: 27.5, height: 6.5))

        // Ceramic handle on the right (x: 325..332)
        let handlePath = CGMutablePath()
        handlePath.addArc(
            center: CGPoint(x: mugRect.maxX - 0.8, y: mugRect.midY + 0.5),
            radius: 6.0,
            startAngle: -.pi * 0.44,
            endAngle: .pi * 0.44,
            clockwise: false
        )
        ctx.setStrokeColor(red: 0.58, green: 0.08, blue: 0.13, alpha: 1.0)
        ctx.setLineWidth(4.4)
        ctx.addPath(handlePath)
        ctx.strokePath()
        ctx.setStrokeColor(red: 0.82, green: 0.16, blue: 0.22, alpha: 1.0)
        ctx.setLineWidth(2.6)
        ctx.addPath(handlePath)
        ctx.strokePath()

        // Candy cane sticking out behind top rim (drawn before front rim overlap)
        ctx.saveGState()
        let canePath = CGMutablePath()
        canePath.move(to: CGPoint(x: cx + 4.8, y: mugRect.minY + 3.0))
        canePath.addLine(to: CGPoint(x: cx + 7.5, y: mugRect.minY - 8.2))
        canePath.addArc(
            center: CGPoint(x: cx + 10.7, y: mugRect.minY - 7.8),
            radius: 3.2,
            startAngle: .pi,
            endAngle: 0.15,
            clockwise: false
        )
        ctx.setStrokeColor(red: 0.99, green: 0.98, blue: 0.97, alpha: 1.0)
        ctx.setLineWidth(3.2)
        ctx.addPath(canePath)
        ctx.strokePath()

        ctx.setStrokeColor(red: 0.86, green: 0.14, blue: 0.20, alpha: 0.96)
        ctx.setLineWidth(2.8)
        ctx.setLineDash(phase: 0, lengths: [2.3, 2.5])
        ctx.addPath(canePath)
        ctx.strokePath()
        ctx.setLineDash(phase: 0, lengths: [])
        ctx.restoreGState()

        // Ruby-red glazed ceramic mug body
        let bodyPath = CGPath(roundedRect: mugRect, cornerWidth: 4.5, cornerHeight: 4.5, transform: nil)
        ctx.saveGState()
        ctx.addPath(bodyPath)
        ctx.clip()
        let mugColors = [
            CGColor(colorSpace: rgbSpace, components: [0.85, 0.18, 0.24, 1.0])!,
            CGColor(colorSpace: rgbSpace, components: [0.68, 0.10, 0.16, 1.0])!,
            CGColor(colorSpace: rgbSpace, components: [0.46, 0.06, 0.10, 1.0])!
        ] as CFArray
        if let grad = CGGradient(colorsSpace: rgbSpace, colors: mugColors, locations: [0.0, 0.58, 1.0]) {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: mugRect.minX, y: mugRect.midY),
                end: CGPoint(x: mugRect.maxX, y: mugRect.midY),
                options: []
            )
        }
        // Glossy vertical ceramic catchlight
        ctx.setFillColor(red: 1.0, green: 0.92, blue: 0.92, alpha: 0.30)
        ctx.fillEllipse(in: CGRect(x: mugRect.minX + 2.8, y: mugRect.minY + 4.5, width: 3.4, height: 13.0))
        ctx.restoreGState()

        ctx.setStrokeColor(red: 0.34, green: 0.04, blue: 0.08, alpha: 0.85)
        ctx.setLineWidth(1.0)
        ctx.addPath(bodyPath)
        ctx.strokePath()

        // Crisp painted white snowflake emblem on front of mug
        drawMiniSnowflakeGlyph(
            in: ctx,
            center: CGPoint(x: cx - 0.5, y: mugRect.midY + 2.2),
            radius: 4.6,
            color: (0.99, 0.97, 0.95, 0.88),
            lineWidth: 1.05
        )

        // Cream ceramic rim + dark hot cocoa surface
        let rimRect = CGRect(x: mugRect.minX - 0.4, y: mugRect.minY - 2.2, width: mugRect.width + 0.8, height: 5.6)
        ctx.setFillColor(red: 0.98, green: 0.96, blue: 0.93, alpha: 1.0)
        ctx.fillEllipse(in: rimRect)
        ctx.setStrokeColor(red: 0.48, green: 0.08, blue: 0.12, alpha: 0.72)
        ctx.setLineWidth(0.85)
        ctx.strokeEllipse(in: rimRect)

        let cocoaRect = rimRect.insetBy(dx: 2.0, dy: 1.2)
        ctx.setFillColor(red: 0.32, green: 0.16, blue: 0.09, alpha: 1.0)
        ctx.fillEllipse(in: cocoaRect)

        // Two tiny bobbing cream marshmallows
        let bob1: CGFloat = controller.lastSettled ? 0 : sin(controller.garlandPhase * 2.1) * 0.65
        let bob2: CGFloat = controller.lastSettled ? 0 : cos(controller.garlandPhase * 2.4 + 1.0) * 0.65
        for (mx, my): (CGFloat, CGFloat) in [(cx - 4.2, cocoaRect.midY - 0.2 + bob1), (cx + 0.6, cocoaRect.midY + 0.2 + bob2)] {
            let mRect = CGRect(x: mx - 2.3, y: my - 1.5, width: 4.6, height: 3.1)
            let mPath = CGPath(roundedRect: mRect, cornerWidth: 1.3, cornerHeight: 1.3, transform: nil)
            ctx.setFillColor(red: 1.0, green: 0.98, blue: 0.94, alpha: 0.98)
            ctx.addPath(mPath)
            ctx.fillPath()
            ctx.setStrokeColor(red: 0.78, green: 0.66, blue: 0.56, alpha: 0.55)
            ctx.setLineWidth(0.6)
            ctx.addPath(mPath)
            ctx.strokePath()
        }

        // Two soft S-curve warm steam wisps (frozen/omitted cleanly when deeply settled)
        if !controller.lastSettled {
            let p = controller.garlandPhase
            for idx in 0..<2 {
                let offset = CGFloat(idx) * 2.1
                let sx = cx - 4.2 + CGFloat(idx) * 6.5
                let drift = sin(p * 1.4 + offset) * 2.6
                let wispAlpha = 0.26 + 0.12 * sin(p * 1.9 + offset)
                let wisp = CGMutablePath()
                wisp.move(to: CGPoint(x: sx, y: mugRect.minY - 3.0))
                wisp.addCurve(
                    to: CGPoint(x: sx + drift * 0.6, y: mugRect.minY - 21.0),
                    control1: CGPoint(x: sx - 4.5 + drift, y: mugRect.minY - 9.5),
                    control2: CGPoint(x: sx + 4.8 - drift, y: mugRect.minY - 15.5)
                )
                ctx.setStrokeColor(red: 1.0, green: 0.97, blue: 0.92, alpha: wispAlpha)
                ctx.setLineWidth(2.0)
                ctx.addPath(wisp)
                ctx.strokePath()
            }
        }

        ctx.restoreGState()
    }

    private static func drawKeyboardSnowFrosting(in ctx: CGContext, accumulation: CGFloat) {
        guard accumulation > 0.02 else { return }
        let amt = max(0, min(1, accumulation))
        let start = CGPoint(x: 109.0, y: 238.0)
        let end = CGPoint(x: 281.0, y: 247.0)

        ctx.saveGState()
        let thickness = 1.4 + amt * 3.1
        let segments = 12
        let path = CGMutablePath()
        path.move(to: CGPoint(x: start.x, y: start.y - 0.5))

        // Upper undulating crest
        for i in 1...segments {
            let t = CGFloat(i) / CGFloat(segments)
            let px = start.x + (end.x - start.x) * t
            let py = start.y + (end.y - start.y) * t
            let ridge = sin(t * .pi * 5.0 + 0.4) * (0.6 + amt * 0.8) + sin(t * .pi) * (0.6 + amt * 1.2)
            path.addLine(to: CGPoint(x: px, y: py - ridge))
        }
        // Lower scalloped melt edge
        for i in stride(from: segments, through: 0, by: -1) {
            let t = CGFloat(i) / CGFloat(segments)
            let px = start.x + (end.x - start.x) * t
            let py = start.y + (end.y - start.y) * t
            let taper = sin(t * .pi)
            let droop = (0.45 + 0.55 * abs(sin(t * .pi * 6.0))) * thickness * (0.35 + 0.65 * taper)
            path.addLine(to: CGPoint(x: px, y: py + droop))
        }
        path.closeSubpath()

        ctx.setFillColor(red: 0.95, green: 0.98, blue: 1.0, alpha: 0.88 * amt)
        ctx.addPath(path)
        ctx.fillPath()

        ctx.setStrokeColor(red: 0.72, green: 0.84, blue: 0.96, alpha: 0.52 * amt)
        ctx.setLineWidth(0.75)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawKeyboardGarland(in ctx: CGContext, controller: ChristmasStageController) {
        let start = CGPoint(x: 103.0, y: 285.0)
        let end = CGPoint(x: 286.0, y: 295.0)
        let swagCount = 3

        ctx.saveGState()

        // 1. 3-swag deep pine braided wire along keyboard front skirt
        let wirePath = CGMutablePath()
        for s in 0..<swagCount {
            let t0 = CGFloat(s) / CGFloat(swagCount)
            let t1 = CGFloat(s + 1) / CGFloat(swagCount)
            let p0 = CGPoint(x: start.x + (end.x - start.x) * t0, y: start.y + (end.y - start.y) * t0)
            let p1 = CGPoint(x: start.x + (end.x - start.x) * t1, y: start.y + (end.y - start.y) * t1)
            let mid = CGPoint(x: (p0.x + p1.x) * 0.5, y: (p0.y + p1.y) * 0.5 + 12.8)
            if s == 0 {
                wirePath.move(to: p0)
            }
            wirePath.addQuadCurve(to: p1, control: mid)
        }

        // Subtle dark drop shadow under wire
        ctx.saveGState()
        ctx.translateBy(x: 0, y: 1.3)
        ctx.setStrokeColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 0.22)
        ctx.setLineWidth(2.6)
        ctx.addPath(wirePath)
        ctx.strokePath()
        ctx.restoreGState()

        // Deep pine cord
        ctx.setStrokeColor(red: 0.09, green: 0.30, blue: 0.18, alpha: 0.96)
        ctx.setLineWidth(2.2)
        ctx.addPath(wirePath)
        ctx.strokePath()

        // Tiny festive pine sprigs tucked along wire
        ctx.setStrokeColor(red: 0.16, green: 0.46, blue: 0.27, alpha: 0.86)
        ctx.setLineWidth(1.0)
        for i in 0..<ChristmasStageController.garlandBulbCount {
            let anchor = ChristmasStageController.garlandBulbAnchor(index: i)
            ctx.move(to: CGPoint(x: anchor.x - 3.0, y: anchor.y - 1.5))
            ctx.addLine(to: CGPoint(x: anchor.x + 2.5, y: anchor.y + 1.0))
            ctx.move(to: CGPoint(x: anchor.x + 3.0, y: anchor.y - 1.6))
            ctx.addLine(to: CGPoint(x: anchor.x - 2.0, y: anchor.y + 0.8))
        }
        ctx.strokePath()

        // 2. 12 teardrop fairy-light bulbs (warm-gold, ruby, emerald, ice-blue) with pendulum sway
        let palette: [(r: CGFloat, g: CGFloat, b: CGFloat)] = [
            (1.00, 0.83, 0.32), // Warm Gold
            (0.98, 0.28, 0.34), // Ruby
            (0.22, 0.84, 0.45), // Emerald
            (0.44, 0.84, 1.00)  // Ice Blue
        ]
        let phase = controller.garlandPhase
        let boost = controller.typingGlowBoost

        for i in 0..<ChristmasStageController.garlandBulbCount {
            let anchor = ChristmasStageController.garlandBulbAnchor(index: i)
            let swing = (i < controller.bulbSwing.count) ? controller.bulbSwing[i] : 0
            let c = palette[i % palette.count]
            let twinkle: CGFloat = controller.lastSettled
                ? 0.55
                : (0.62 + 0.38 * (0.5 + 0.5 * sin(phase * 2.3 + CGFloat(i) * 1.05)))
            let energy = min(1.0, twinkle + boost * 0.45)

            ctx.saveGState()
            ctx.translateBy(x: anchor.x, y: anchor.y)
            ctx.rotate(by: swing)

            // Soft glowing halo
            drawSoftGlow(
                in: ctx,
                center: CGPoint(x: 0, y: 4.8),
                radius: 5.5 + energy * 4.2,
                r: c.r,
                g: c.g,
                b: c.b,
                alpha: 0.26 + energy * 0.28
            )

            // Metallic gold socket cap
            ctx.setFillColor(red: 0.86, green: 0.70, blue: 0.26, alpha: 1.0)
            ctx.fill(CGRect(x: -1.35, y: -0.6, width: 2.7, height: 2.2))

            // Teardrop glass bulb
            let bulbPath = CGMutablePath()
            bulbPath.move(to: CGPoint(x: -1.1, y: 1.4))
            bulbPath.addCurve(
                to: CGPoint(x: 0, y: 7.4),
                control1: CGPoint(x: -2.8, y: 3.6),
                control2: CGPoint(x: -2.2, y: 7.4)
            )
            bulbPath.addCurve(
                to: CGPoint(x: 1.1, y: 1.4),
                control1: CGPoint(x: 2.2, y: 7.4),
                control2: CGPoint(x: 2.8, y: 3.6)
            )
            bulbPath.closeSubpath()

            ctx.setFillColor(red: c.r, green: c.g, blue: c.b, alpha: 0.86 + energy * 0.14)
            ctx.addPath(bulbPath)
            ctx.fillPath()

            // Crisp bright filament catchlight inside bulb
            ctx.setFillColor(red: 1.0, green: 0.99, blue: 0.95, alpha: 0.72 + energy * 0.25)
            ctx.fillEllipse(in: CGRect(x: -0.9, y: 2.8, width: 1.6, height: 2.3))

            ctx.restoreGState()
        }

        ctx.restoreGState()
    }

    // MARK: - 2. Foreground Overlay (Snowfall, Bursts, Sky Events, Duo Snowballs)

    static func drawForegroundOverlay(
        in ctx: CGContext,
        controller: ChristmasStageController,
        isDuo: Bool,
        canvasSize: CGSize,
        flipped: Bool
    ) {
        let settings = CatSettings.shared
        guard settings.effectiveChristmasActive else { return }
        _ = isDuo

        ctx.saveGState()
        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)
        if flipped {
            ctx.translateBy(x: canvasSize.width, y: 0)
            ctx.scaleBy(x: -1, y: 1)
        }

        // 1. Sky event: shooting star OR Dec 24-25 golden reindeer sleigh silhouette
        if !controller.lastSettled, let sky = controller.activeSkyEvent {
            drawSkyEvent(in: ctx, event: sky, phase: controller.garlandPhase)
        }

        // 2. Pooled 16 warm candle-lit / 6-arm crystal snowflakes (frozen/omitted in deep sleep)
        if settings.christmasSnow && !controller.lastSettled {
            for flake in controller.snowflakes {
                let rect = CGRect(
                    x: -flake.size * 0.5,
                    y: -flake.size * 0.5,
                    width: flake.size,
                    height: flake.size
                )
                ctx.saveGState()
                ctx.translateBy(x: flake.x, y: flake.y)
                ctx.setAlpha(flake.alpha)
                if flake.layer == 2, let sprite = crystalFlakeSprite {
                    ctx.rotate(by: flake.rotation)
                    ctx.draw(sprite, in: rect)
                } else if let sprite = warmHaloSprite {
                    ctx.draw(sprite, in: rect)
                } else {
                    ctx.setFillColor(red: 1.0, green: 0.97, blue: 0.90, alpha: flake.alpha)
                    ctx.fillEllipse(in: rect)
                }
                ctx.restoreGState()
            }
        }

        // 3. Shake-off & snowball impact snow burst specks
        if !controller.lastSettled {
            for speck in controller.snowBursts {
                let lifeFrac = max(0, min(1, 1.0 - speck.age / max(0.01, speck.lifetime)))
                let r = speck.size * (0.45 + 0.55 * lifeFrac)
                if speck.warmTint {
                    ctx.setFillColor(red: 1.0, green: 0.95, blue: 0.80, alpha: 0.90 * lifeFrac)
                } else {
                    ctx.setFillColor(red: 0.94, green: 0.98, blue: 1.0, alpha: 0.92 * lifeFrac)
                }
                ctx.fillEllipse(in: CGRect(x: speck.x - r * 0.5, y: speck.y - r * 0.5, width: r, height: r))
            }
        }

        // 4. Duo snowball arcs + frost trail
        if !controller.lastSettled {
            for ball in controller.snowballs {
                drawSnowballArc(in: ctx, ball: ball)
            }
        }

        // 5. Persistent 2-click interactive 3D blind box, resting keepsake & confetti burst
        let stageRect = CGRect(origin: .zero, size: canvasSize)
        if controller.giftPhase != .hidden || !controller.giftConfetti.isEmpty {
            drawInteractiveGiftAndConfetti(
                in: ctx,
                controller: controller,
                stageRect: stageRect,
                isDuo: isDuo
            )
        }

        ctx.restoreGState()

        // 6. Un-mirrored floating pill callout & prize reveal banner (drawn after restoring flip!)
        if controller.giftPhase != .hidden || controller.giftBannerTimer > 0 {
            drawInteractiveGiftCallouts(
                in: ctx,
                controller: controller,
                stageRect: stageRect,
                isDuo: isDuo,
                flipped: flipped
            )
        }
    }

    // MARK: - 2B. Persistent 2-Click Interactive Blind Box, Keepsake, Confetti & Callouts

    private struct CachedGiftTextLine {
        let line: CTLine
        let width: CGFloat
        let ascent: CGFloat
        let descent: CGFloat
    }

    private struct GiftTextCacheKey: Hashable {
        let text: String
        let style: Int
    }

    private static var giftTextCache: [GiftTextCacheKey: CachedGiftTextLine] = [:]
    private static let giftPillFont: CTFont =
        CTFontCreateUIFontForLanguage(.emphasizedSystem, 10.0, nil)
        ?? CTFontCreateWithName("HelveticaNeue-Bold" as CFString, 10.0, nil)
    private static let giftBannerFont: CTFont =
        CTFontCreateUIFontForLanguage(.emphasizedSystem, 10.8, nil)
        ?? CTFontCreateWithName("HelveticaNeue-Bold" as CFString, 10.8, nil)
    private static let giftWhiteColor = CGColor(colorSpace: rgbSpace, components: [1.0, 0.99, 0.95, 1.0])!
    private static let giftGoldColor = CGColor(colorSpace: rgbSpace, components: [1.0, 0.92, 0.54, 1.0])!

    private static func cachedGiftTextLine(_ text: String, style: Int) -> CachedGiftTextLine {
        let key = GiftTextCacheKey(text: text, style: style)
        if let hit = giftTextCache[key] { return hit }
        if giftTextCache.count >= 48 {
            giftTextCache.removeAll(keepingCapacity: true)
        }
        let font = (style == 0) ? giftPillFont : giftBannerFont
        let color = (style == 2) ? giftGoldColor : giftWhiteColor
        let attrs: [CFString: Any] = [
            kCTFontAttributeName: font,
            kCTForegroundColorAttributeName: color
        ]
        let attrStr = CFAttributedStringCreate(nil, text as CFString, attrs as CFDictionary)!
        let line = CTLineCreateWithAttributedString(attrStr)
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        var leading: CGFloat = 0
        let width = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))
        let created = CachedGiftTextLine(line: line, width: width, ascent: ascent, descent: descent)
        giftTextCache[key] = created
        return created
    }

    private static func drawFourPointSparkle(
        in ctx: CGContext,
        center: CGPoint,
        radius: CGFloat,
        color: (CGFloat, CGFloat, CGFloat, CGFloat)
    ) {
        guard radius > 0.4, color.3 > 0.01 else { return }
        let inner = radius * 0.28
        let path = CGMutablePath()
        path.move(to: CGPoint(x: center.x, y: center.y - radius))
        path.addQuadCurve(to: CGPoint(x: center.x + radius, y: center.y), control: CGPoint(x: center.x + inner, y: center.y - inner))
        path.addQuadCurve(to: CGPoint(x: center.x, y: center.y + radius), control: CGPoint(x: center.x + inner, y: center.y + inner))
        path.addQuadCurve(to: CGPoint(x: center.x - radius, y: center.y), control: CGPoint(x: center.x - inner, y: center.y + inner))
        path.addQuadCurve(to: CGPoint(x: center.x, y: center.y - radius), control: CGPoint(x: center.x - inner, y: center.y - inner))
        path.closeSubpath()
        ctx.setFillColor(red: color.0, green: color.1, blue: color.2, alpha: color.3)
        ctx.addPath(path)
        ctx.fillPath()
    }

    private static func drawInteractiveGiftAndConfetti(
        in ctx: CGContext,
        controller: ChristmasStageController,
        stageRect: CGRect,
        isDuo: Bool
    ) {
        let anchor = controller.giftAnchorPoint(in: stageRect, isDuo: isDuo)
        let frozen = controller.lastSettled
        let phase = controller.giftPhase
        let elapsed = controller.giftPhaseElapsed

        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        switch phase {
        case .hidden:
            break

        case .waitingUnopened:
            // Smooth bouncy entrance pop-in over first 0.38s
            let enterU = min(1.0, elapsed / 0.38)
            let enterScale: CGFloat = enterU < 1.0
                ? (0.28 + 0.72 * (1.0 - pow(1.0 - enterU, 3.0)) + sin(enterU * .pi) * 0.14)
                : 1.0
            // Lively periodic anticipation wiggle/hop every ~2.8s (frozen in deep sleep!)
            var tilt: CGFloat = 0
            var hopY: CGFloat = 0
            var squashX: CGFloat = 1.0
            var squashY: CGFloat = 1.0
            var sparkleGlow: CGFloat = 0
            if !frozen {
                let cycle = elapsed.truncatingRemainder(dividingBy: 2.8)
                if cycle < 0.68 {
                    let u = cycle / 0.68
                    let env = sin(u * .pi)
                    tilt = sin(u * .pi * 4.0) * 0.095 * env
                    hopY = -abs(sin(u * .pi * 2.0)) * 4.2 * env
                    squashX = 1.0 - 0.06 * env * abs(sin(u * .pi * 2.0))
                    squashY = 1.0 + 0.07 * env * abs(sin(u * .pi * 2.0))
                    sparkleGlow = env
                } else {
                    // Subtle warm ambient pulse
                    sparkleGlow = 0.25 + 0.20 * (0.5 + 0.5 * sin(controller.giftWobblePhase))
                }
            }

            drawInteractive3DBox(
                in: ctx,
                anchor: anchor,
                scaleX: enterScale * squashX,
                scaleY: enterScale * squashY,
                tilt: tilt,
                hopY: hopY,
                lidLift: 0,
                lidTilt: 0,
                lidOffsetX: 0,
                lidAlpha: 1.0,
                boxAlpha: 1.0,
                rimGlow: frozen ? 0.26 : (0.34 + sparkleGlow * 0.24),
                peekGlow: 0
            )

            // Twinkling golden 4-point sparkles around the unopened gift when awake
            if !frozen {
                let sPhase = controller.giftWobblePhase
                let stars: [(dx: CGFloat, dy: CGFloat, phaseOff: CGFloat, maxR: CGFloat)] = [
                    (-18.5, -34.0, 0.0, 4.4),
                    (22.5, -36.5, 2.1, 4.0),
                    (19.0, -14.5, 4.2, 3.3)
                ]
                for st in stars {
                    let tw = max(0, sin(sPhase * 1.45 + st.phaseOff))
                    let r = st.maxR * (0.35 + 0.65 * tw) * enterScale
                    drawFourPointSparkle(
                        in: ctx,
                        center: CGPoint(x: anchor.x + st.dx, y: anchor.y + st.dy + hopY * 0.5),
                        radius: r,
                        color: (1.0, 0.93, 0.52, 0.45 + 0.52 * tw)
                    )
                }
            }

        case .pouncedOnce:
            // Click 1: playful tilt/squash + loosened lid popping slightly up + warm golden glow peeking out!
            let hitU = min(1.0, elapsed / 0.42)
            let damped = exp(-hitU * 3.8)
            let tilt: CGFloat = frozen
                ? -0.05
                : (-0.05 + sin(hitU * .pi * 3.5) * 0.13 * damped + sin(controller.giftWobblePhase * 0.85) * 0.032)
            let squash = frozen ? 0.0 : (sin(hitU * .pi * 2.0) * 0.10 * damped)
            let lidLift: CGFloat = frozen ? 3.8 : (3.8 + sin(controller.giftWobblePhase * 1.1) * 1.1 + damped * 1.6)
            let lidTilt: CGFloat = -0.14 - (frozen ? 0.0 : damped * 0.07)

            drawInteractive3DBox(
                in: ctx,
                anchor: anchor,
                scaleX: 1.0 + squash,
                scaleY: 1.0 - squash * 0.9,
                tilt: tilt,
                hopY: frozen ? 0 : -abs(sin(hitU * .pi)) * 3.2 * damped,
                lidLift: lidLift,
                lidTilt: lidTilt,
                lidOffsetX: -1.5,
                lidAlpha: 1.0,
                boxAlpha: 1.0,
                rimGlow: frozen ? 0.35 : 0.62,
                peekGlow: frozen ? 0.42 : (0.68 + 0.24 * sin(controller.giftWobblePhase * 1.6))
            )

            if !frozen {
                let sPhase = controller.giftWobblePhase * 1.5
                drawFourPointSparkle(
                    in: ctx,
                    center: CGPoint(x: anchor.x - 16.0, y: anchor.y - 39.0),
                    radius: 4.8 * (0.6 + 0.4 * sin(sPhase)),
                    color: (1.0, 0.95, 0.58, 0.95)
                )
                drawFourPointSparkle(
                    in: ctx,
                    center: CGPoint(x: anchor.x + 21.0, y: anchor.y - 38.0),
                    radius: 4.4 * (0.6 + 0.4 * cos(sPhase + 1.1)),
                    color: (1.0, 0.90, 0.44, 0.92)
                )
            }

        case .unwrappedBurst:
            // Click 2: lid flies off & fades, box dissolves smoothly, collectible prize hops out & lands on desk!
            let u = max(0, min(1.0, elapsed / 1.40))
            let boxAlpha = max(0, min(1.0, 1.0 - (u - 0.28) / 0.36))
            let lidFlyU = min(1.0, u / 0.58)
            let lidAlpha = max(0, 1.0 - lidFlyU * lidFlyU)
            let lidOffsetX = -20.0 * lidFlyU
            let lidLift = 44.0 * lidFlyU - 22.0 * lidFlyU * lidFlyU
            let lidTilt = -0.22 - 1.35 * lidFlyU

            if boxAlpha > 0.01 {
                let popScale = 1.0 + sin(min(1.0, u / 0.22) * .pi) * 0.14
                drawInteractive3DBox(
                    in: ctx,
                    anchor: anchor,
                    scaleX: popScale,
                    scaleY: 2.0 - popScale,
                    tilt: 0,
                    hopY: 0,
                    lidLift: lidLift,
                    lidTilt: lidTilt,
                    lidOffsetX: lidOffsetX,
                    lidAlpha: lidAlpha,
                    boxAlpha: boxAlpha,
                    rimGlow: 0.65 * boxAlpha,
                    peekGlow: 0.85 * boxAlpha
                )
            }

            if let prize = controller.activeGiftPrize {
                let popU = min(1.0, u / 0.52)
                let elasticScale: CGFloat = popU < 1.0
                    ? (0.20 + 0.80 * (1.0 - pow(1.0 - popU, 3.0)) + sin(popU * .pi) * 0.28)
                    : 1.0
                let hopArc = sin(min(1.0, u / 0.72) * .pi) * 20.0
                let baseCenter = CGPoint(x: anchor.x, y: anchor.y - 16.5)
                let prizeCenter = CGPoint(x: baseCenter.x, y: baseCenter.y - hopArc)

                // Soft celebration glow expanding behind popped keepsake
                let glowAlpha = prize.isSecretRare ? 0.68 : (0.55 * (1.0 - u * 0.45))
                drawSoftGlow(
                    in: ctx,
                    center: prizeCenter,
                    radius: prize.isSecretRare ? 28.0 : 22.0,
                    r: 1.0,
                    g: 0.88,
                    b: 0.38,
                    alpha: glowAlpha
                )

                // Contact shadow fading in as box clears and keepsake lands
                let shadowAlpha = max(0, min(0.24, (u - 0.30) * 0.6))
                if shadowAlpha > 0.005 {
                    ctx.setFillColor(red: 0, green: 0, blue: 0, alpha: shadowAlpha)
                    ctx.fillEllipse(in: CGRect(x: anchor.x - 14.5, y: anchor.y - 3.5, width: 29.0, height: 6.5))
                }

                ctx.saveGState()
                ctx.translateBy(x: prizeCenter.x, y: prizeCenter.y)
                ctx.scaleBy(x: 1.32 * elasticScale, y: 1.32 * elasticScale)
                drawGiftPrizeIcon(
                    in: ctx,
                    prize: prize,
                    center: .zero,
                    haloPhase: frozen ? 0 : controller.garlandPhase * 0.85
                )
                ctx.restoreGState()
            }

        case .keepsakeResting:
            if let prize = controller.activeGiftPrize {
                var hopY: CGFloat = 0
                var sx: CGFloat = 1.0
                var sy: CGFloat = 1.0
                if controller.keepsakeBounceTimer > 0 {
                    let b = 1.0 - min(1.0, controller.keepsakeBounceTimer / 0.65)
                    let hop = sin(b * .pi)
                    let damp = exp(-b * 2.4)
                    hopY = -hop * 12.5
                    let squash = sin(b * .pi * 2.5) * 0.16 * damp
                    sx = 1.0 + squash
                    sy = 1.0 - squash * 0.85
                }

                // Ground contact shadow
                let shadowScale = max(0.68, 1.0 + hopY * 0.022)
                ctx.setFillColor(red: 0, green: 0, blue: 0, alpha: 0.24)
                ctx.fillEllipse(in: CGRect(
                    x: anchor.x - 14.5 * shadowScale,
                    y: anchor.y - 3.5,
                    width: 29.0 * shadowScale,
                    height: 6.5 * shadowScale
                ))

                let center = CGPoint(x: anchor.x, y: anchor.y - 16.5 + hopY)
                if prize.isSecretRare {
                    drawSoftGlow(
                        in: ctx,
                        center: center,
                        radius: 22.0,
                        r: 1.0,
                        g: 0.86,
                        b: 0.34,
                        alpha: frozen ? 0.28 : (0.34 + 0.12 * sin(controller.garlandPhase * 2.0))
                    )
                }

                ctx.saveGState()
                ctx.translateBy(x: center.x, y: center.y)
                ctx.scaleBy(x: 1.32 * sx, y: 1.32 * sy)
                drawGiftPrizeIcon(
                    in: ctx,
                    prize: prize,
                    center: .zero,
                    haloPhase: frozen ? 0 : controller.garlandPhase * 0.65
                )
                ctx.restoreGState()
            }
        }

        // Lively confetti & 4-point star particles relative to the blind box anchor
        if !controller.giftConfetti.isEmpty {
            let palette: [(CGFloat, CGFloat, CGFloat)] = [
                (0.92, 0.20, 0.27), // Ruby
                (0.98, 0.82, 0.30), // Satin Gold
                (0.18, 0.76, 0.42), // Emerald
                (0.38, 0.80, 1.00), // Ice Cyan
                (1.00, 0.98, 0.92)  // Snow Cream
            ]
            for (idx, p) in controller.giftConfetti.enumerated() {
                let lifeFrac = max(0, min(1.0, 1.0 - p.age / max(0.05, p.lifetime)))
                let fade = min(1.0, lifeFrac * 1.45)
                guard fade > 0.01 else { continue }
                let c = palette[abs(p.colorIndex) % palette.count]
                let px = anchor.x + p.x
                let py = anchor.y + p.y

                ctx.saveGState()
                ctx.translateBy(x: px, y: py)
                ctx.rotate(by: p.rotation)
                if idx % 3 == 0 {
                    drawFourPointSparkle(
                        in: ctx,
                        center: .zero,
                        radius: p.size * 0.78,
                        color: (c.0, c.1, c.2, fade)
                    )
                } else {
                    let w = p.size * 1.15
                    let h = p.size * 0.56
                    ctx.setFillColor(red: c.0, green: c.1, blue: c.2, alpha: fade)
                    ctx.fill(CGRect(x: -w * 0.5, y: -h * 0.5, width: w, height: h))
                }
                ctx.restoreGState()
            }
        }

        ctx.restoreGState()
    }

    private static func drawInteractive3DBox(
        in ctx: CGContext,
        anchor: CGPoint,
        scaleX: CGFloat,
        scaleY: CGFloat,
        tilt: CGFloat,
        hopY: CGFloat,
        lidLift: CGFloat,
        lidTilt: CGFloat,
        lidOffsetX: CGFloat,
        lidAlpha: CGFloat,
        boxAlpha: CGFloat,
        rimGlow: CGFloat,
        peekGlow: CGFloat
    ) {
        let boxW: CGFloat = 30.0
        let boxH: CGFloat = 24.0
        let depthX: CGFloat = 6.8
        let depthY: CGFloat = -4.6
        let halfW = boxW * 0.5

        ctx.saveGState()
        ctx.setAlpha(boxAlpha)

        // Soft ground contact shadow (shrinks slightly when box hops!)
        let shadowScale = max(0.75, 1.0 + hopY * 0.03)
        ctx.setFillColor(red: 0, green: 0, blue: 0, alpha: 0.26)
        ctx.fillEllipse(in: CGRect(
            x: anchor.x - 17.5 * shadowScale + 2.5,
            y: anchor.y - 4.2,
            width: 39.5 * shadowScale,
            height: 8.2 * shadowScale
        ))

        // Warm golden festive rim halo behind box
        if rimGlow > 0.01 {
            drawSoftGlow(
                in: ctx,
                center: CGPoint(x: anchor.x + 2.0, y: anchor.y - 18.0 + hopY),
                radius: 28.0,
                r: 1.0,
                g: 0.85,
                b: 0.36,
                alpha: rimGlow
            )
        }

        ctx.translateBy(x: anchor.x, y: anchor.y + hopY)
        ctx.rotate(by: tilt)
        ctx.scaleBy(x: scaleX, y: scaleY)

        // 1. 3D Right Side Face (#B21726 -> #88101C)
        let sidePath = CGMutablePath()
        sidePath.move(to: CGPoint(x: halfW, y: 0))
        sidePath.addLine(to: CGPoint(x: halfW + depthX, y: depthY))
        sidePath.addLine(to: CGPoint(x: halfW + depthX, y: -boxH + depthY))
        sidePath.addLine(to: CGPoint(x: halfW, y: -boxH))
        sidePath.closeSubpath()

        ctx.saveGState()
        ctx.addPath(sidePath)
        ctx.clip()
        let sideColors = [
            CGColor(colorSpace: rgbSpace, components: [0.70, 0.09, 0.15, 1.0])!, // #B21726
            CGColor(colorSpace: rgbSpace, components: [0.54, 0.06, 0.11, 1.0])!
        ] as CFArray
        if let grad = CGGradient(colorsSpace: rgbSpace, colors: sideColors, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: halfW, y: -boxH),
                end: CGPoint(x: halfW + depthX, y: 0),
                options: []
            )
        }
        ctx.restoreGState()

        // Vertical gold satin ribbon on right 3D side
        let sideRibbon = CGMutablePath()
        sideRibbon.move(to: CGPoint(x: halfW + depthX * 0.36, y: depthY * 0.36))
        sideRibbon.addLine(to: CGPoint(x: halfW + depthX * 0.68, y: depthY * 0.68))
        sideRibbon.addLine(to: CGPoint(x: halfW + depthX * 0.68, y: -boxH + depthY * 0.68))
        sideRibbon.addLine(to: CGPoint(x: halfW + depthX * 0.36, y: -boxH + depthY * 0.36))
        sideRibbon.closeSubpath()
        ctx.setFillColor(red: 0.85, green: 0.68, blue: 0.22, alpha: 0.98)
        ctx.addPath(sideRibbon)
        ctx.fillPath()

        // Horizontal gold band on right 3D side
        let sideBandY: CGFloat = -boxH * 0.50
        let sideBand = CGMutablePath()
        sideBand.move(to: CGPoint(x: halfW, y: sideBandY - 2.1))
        sideBand.addLine(to: CGPoint(x: halfW + depthX, y: sideBandY - 2.1 + depthY))
        sideBand.addLine(to: CGPoint(x: halfW + depthX, y: sideBandY + 2.1 + depthY))
        sideBand.addLine(to: CGPoint(x: halfW, y: sideBandY + 2.1))
        sideBand.closeSubpath()
        ctx.addPath(sideBand)
        ctx.fillPath()

        ctx.setStrokeColor(red: 0.40, green: 0.04, blue: 0.08, alpha: 0.85)
        ctx.setLineWidth(1.0)
        ctx.addPath(sidePath)
        ctx.strokePath()

        // 2. Front Face (#D92332 -> #BA1625)
        let frontRect = CGRect(x: -halfW, y: -boxH, width: boxW, height: boxH)
        let frontPath = CGPath(roundedRect: frontRect, cornerWidth: 2.2, cornerHeight: 2.2, transform: nil)
        ctx.saveGState()
        ctx.addPath(frontPath)
        ctx.clip()
        let frontColors = [
            CGColor(colorSpace: rgbSpace, components: [0.89, 0.17, 0.24, 1.0])!,
            CGColor(colorSpace: rgbSpace, components: [0.85, 0.14, 0.20, 1.0])!, // #D92332
            CGColor(colorSpace: rgbSpace, components: [0.71, 0.09, 0.15, 1.0])!
        ] as CFArray
        if let grad = CGGradient(colorsSpace: rgbSpace, colors: frontColors, locations: [0.0, 0.52, 1.0]) {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: -halfW, y: -boxH),
                end: CGPoint(x: halfW, y: 0),
                options: []
            )
        }
        // Subtle glossy diagonal sheen
        ctx.setFillColor(red: 1.0, green: 0.90, blue: 0.90, alpha: 0.14)
        ctx.fill(CGRect(x: -halfW + 2.2, y: -boxH + 1.5, width: 5.5, height: boxH - 3.0))
        ctx.restoreGState()

        // Satin gold cross-ribbon on front face (#F2C94C)
        ctx.setFillColor(red: 0.95, green: 0.79, blue: 0.30, alpha: 1.0)
        ctx.fill(CGRect(x: -2.8, y: -boxH, width: 5.6, height: boxH))
        ctx.fill(CGRect(x: -halfW, y: -boxH * 0.50 - 2.1, width: boxW, height: 4.2))
        // Satin highlight stripe along vertical ribbon center
        ctx.setFillColor(red: 1.0, green: 0.94, blue: 0.68, alpha: 0.62)
        ctx.fill(CGRect(x: -0.9, y: -boxH, width: 1.5, height: boxH))

        ctx.setStrokeColor(red: 0.45, green: 0.05, blue: 0.09, alpha: 0.85)
        ctx.setLineWidth(1.05)
        ctx.addPath(frontPath)
        ctx.strokePath()

        // Warm golden interior peek glow when lid pops up after Click 1
        if peekGlow > 0.01 {
            drawSoftGlow(
                in: ctx,
                center: CGPoint(x: 2.0, y: -boxH - 1.5),
                radius: 17.5,
                r: 1.0,
                g: 0.92,
                b: 0.46,
                alpha: peekGlow
            )
            ctx.setFillColor(red: 1.0, green: 0.94, blue: 0.62, alpha: min(0.95, peekGlow))
            ctx.fillEllipse(in: CGRect(x: -halfW + 3.0, y: -boxH - 3.0, width: boxW - 4.0, height: 5.5))
        }

        // 3. 3D Overhanging Lid + Top Bevel + Lush Double-Loop Golden Satin Bow
        if lidAlpha > 0.01 {
            ctx.saveGState()
            ctx.setAlpha(boxAlpha * lidAlpha)
            ctx.translateBy(x: -halfW + lidOffsetX, y: -boxH - lidLift)
            ctx.rotate(by: lidTilt)
            ctx.translateBy(x: halfW, y: 0)

            let lidW = boxW + 4.4
            let lidHalfW = lidW * 0.5
            let lidH: CGFloat = 6.8

            // Top 3D parallelogram of lid
            let lidTop = CGMutablePath()
            lidTop.move(to: CGPoint(x: -lidHalfW, y: -lidH))
            lidTop.addLine(to: CGPoint(x: -lidHalfW + depthX, y: -lidH + depthY))
            lidTop.addLine(to: CGPoint(x: lidHalfW + depthX, y: -lidH + depthY))
            lidTop.addLine(to: CGPoint(x: lidHalfW, y: -lidH))
            lidTop.closeSubpath()
            ctx.setFillColor(red: 0.92, green: 0.22, blue: 0.29, alpha: 1.0)
            ctx.addPath(lidTop)
            ctx.fillPath()

            // Top lid gold cross-ribbon stripes
            let topRibV = CGMutablePath()
            topRibV.move(to: CGPoint(x: -2.9, y: -lidH))
            topRibV.addLine(to: CGPoint(x: -2.9 + depthX, y: -lidH + depthY))
            topRibV.addLine(to: CGPoint(x: 2.9 + depthX, y: -lidH + depthY))
            topRibV.addLine(to: CGPoint(x: 2.9, y: -lidH))
            topRibV.closeSubpath()
            ctx.setFillColor(red: 0.98, green: 0.84, blue: 0.36, alpha: 1.0)
            ctx.addPath(topRibV)
            ctx.fillPath()

            let topRibH = CGMutablePath()
            topRibH.move(to: CGPoint(x: -lidHalfW + depthX * 0.36, y: -lidH + depthY * 0.36))
            topRibH.addLine(to: CGPoint(x: lidHalfW + depthX * 0.36, y: -lidH + depthY * 0.36))
            topRibH.addLine(to: CGPoint(x: lidHalfW + depthX * 0.68, y: -lidH + depthY * 0.68))
            topRibH.addLine(to: CGPoint(x: -lidHalfW + depthX * 0.68, y: -lidH + depthY * 0.68))
            topRibH.closeSubpath()
            ctx.addPath(topRibH)
            ctx.fillPath()

            ctx.setStrokeColor(red: 0.50, green: 0.06, blue: 0.11, alpha: 0.82)
            ctx.setLineWidth(0.95)
            ctx.addPath(lidTop)
            ctx.strokePath()

            // Lid 3D right edge
            let lidSide = CGMutablePath()
            lidSide.move(to: CGPoint(x: lidHalfW, y: 0.5))
            lidSide.addLine(to: CGPoint(x: lidHalfW + depthX, y: 0.5 + depthY))
            lidSide.addLine(to: CGPoint(x: lidHalfW + depthX, y: -lidH + depthY))
            lidSide.addLine(to: CGPoint(x: lidHalfW, y: -lidH))
            lidSide.closeSubpath()
            ctx.setFillColor(red: 0.68, green: 0.09, blue: 0.14, alpha: 1.0)
            ctx.addPath(lidSide)
            ctx.fillPath()
            ctx.setStrokeColor(red: 0.42, green: 0.04, blue: 0.08, alpha: 0.82)
            ctx.setLineWidth(0.95)
            ctx.addPath(lidSide)
            ctx.strokePath()

            // Lid front skirt
            let lidFrontRect = CGRect(x: -lidHalfW, y: -lidH, width: lidW, height: lidH + 0.5)
            let lidFrontPath = CGPath(roundedRect: lidFrontRect, cornerWidth: 1.8, cornerHeight: 1.8, transform: nil)
            ctx.setFillColor(red: 0.88, green: 0.16, blue: 0.23, alpha: 1.0)
            ctx.addPath(lidFrontPath)
            ctx.fillPath()
            ctx.setFillColor(red: 0.96, green: 0.81, blue: 0.32, alpha: 1.0)
            ctx.fill(CGRect(x: -2.9, y: -lidH, width: 5.8, height: lidH + 0.5))
            ctx.setStrokeColor(red: 0.46, green: 0.05, blue: 0.10, alpha: 0.85)
            ctx.setLineWidth(1.0)
            ctx.addPath(lidFrontPath)
            ctx.strokePath()

            // Lush double-loop golden satin bow perched on top center of lid
            let bowCenter = CGPoint(x: depthX * 0.48, y: -lidH + depthY * 0.48)
            let bowLift = min(2.4, lidLift * 0.35)
            ctx.saveGState()
            ctx.translateBy(x: bowCenter.x, y: bowCenter.y - bowLift)

            // Back loops (slightly deeper gold)
            for sign: CGFloat in [-1, 1] {
                let backLoop = CGMutablePath()
                backLoop.move(to: .zero)
                backLoop.addCurve(
                    to: CGPoint(x: sign * 11.2, y: -5.8),
                    control1: CGPoint(x: sign * 3.5, y: -9.8),
                    control2: CGPoint(x: sign * 12.0, y: -9.6)
                )
                backLoop.addCurve(
                    to: .zero,
                    control1: CGPoint(x: sign * 10.6, y: -1.4),
                    control2: CGPoint(x: sign * 4.2, y: 0.6)
                )
                backLoop.closeSubpath()
                ctx.setFillColor(red: 0.92, green: 0.72, blue: 0.20, alpha: 1.0)
                ctx.addPath(backLoop)
                ctx.fillPath()
                ctx.setStrokeColor(red: 0.66, green: 0.46, blue: 0.08, alpha: 0.85)
                ctx.setLineWidth(0.95)
                ctx.addPath(backLoop)
                ctx.strokePath()
            }

            // Front fuller satin loops (#F2C94C -> #FFE88E)
            for sign: CGFloat in [-1, 1] {
                let frontLoop = CGMutablePath()
                frontLoop.move(to: .zero)
                frontLoop.addCurve(
                    to: CGPoint(x: sign * 8.6, y: -3.2),
                    control1: CGPoint(x: sign * 2.2, y: -7.8),
                    control2: CGPoint(x: sign * 9.5, y: -7.0)
                )
                frontLoop.addCurve(
                    to: .zero,
                    control1: CGPoint(x: sign * 7.8, y: 0.6),
                    control2: CGPoint(x: sign * 3.2, y: 1.2)
                )
                frontLoop.closeSubpath()
                ctx.setFillColor(red: 0.99, green: 0.86, blue: 0.40, alpha: 1.0)
                ctx.addPath(frontLoop)
                ctx.fillPath()
                ctx.setStrokeColor(red: 0.72, green: 0.50, blue: 0.10, alpha: 0.80)
                ctx.setLineWidth(0.85)
                ctx.addPath(frontLoop)
                ctx.strokePath()
            }

            // Center satin knot jewel
            let knotRect = CGRect(x: -2.8, y: -2.6, width: 5.6, height: 4.8)
            let knotPath = CGPath(roundedRect: knotRect, cornerWidth: 1.6, cornerHeight: 1.6, transform: nil)
            ctx.setFillColor(red: 1.0, green: 0.91, blue: 0.50, alpha: 1.0)
            ctx.addPath(knotPath)
            ctx.fillPath()
            ctx.setStrokeColor(red: 0.70, green: 0.48, blue: 0.08, alpha: 0.85)
            ctx.setLineWidth(0.85)
            ctx.addPath(knotPath)
            ctx.strokePath()

            ctx.restoreGState()
            ctx.restoreGState()
        }

        ctx.restoreGState()
    }

    private static func drawInteractiveGiftCallouts(
        in ctx: CGContext,
        controller: ChristmasStageController,
        stageRect: CGRect,
        isDuo: Bool,
        flipped: Bool
    ) {
        guard !controller.lastSettled else { return }
        let rawAnchor = controller.giftAnchorPoint(in: stageRect, isDuo: isDuo)
        let displayX = flipped ? (stageRect.width - rawAnchor.x) : rawAnchor.x

        ctx.saveGState()

        // 1. Crisp bobbing "Click to open!" pill while blind box awaits Click 1 or Click 2
        if controller.giftPhase == .waitingUnopened || controller.giftPhase == .pouncedOnce {
            let enterAlpha = min(1.0, controller.giftPhaseElapsed / 0.25)
            let isPounced = (controller.giftPhase == .pouncedOnce)
            let bob = sin(controller.giftWobblePhase * 1.15) * (isPounced ? 1.4 : 1.8)
            let hintText = L10n.christmasGiftTapToOpenHint
            let tl = cachedGiftTextLine(hintText, style: 0)
            let pillW = max(56.0, tl.width + 16.0)
            let pillH: CGFloat = 18.0
            let clampedCX = max(stageRect.minX + pillW * 0.5 + 6.0, min(stageRect.maxX - pillW * 0.5 - 6.0, displayX + (flipped ? -2.0 : 2.0)))
            let pillCY = rawAnchor.y - (isPounced ? 63.0 : 57.0) + bob

            ctx.saveGState()
            ctx.setAlpha(enterAlpha)
            let pillRect = CGRect(x: clampedCX - pillW * 0.5, y: pillCY - pillH * 0.5, width: pillW, height: pillH)
            let pillPath = CGPath(roundedRect: pillRect, cornerWidth: pillH * 0.5, cornerHeight: pillH * 0.5, transform: nil)

            // Soft drop shadow
            ctx.saveGState()
            ctx.translateBy(x: 0, y: 1.5)
            ctx.setFillColor(red: 0, green: 0, blue: 0, alpha: 0.28)
            ctx.addPath(pillPath)
            ctx.fillPath()
            ctx.restoreGState()

            // Festive deep-ruby pill with warm satin-gold rim
            ctx.setFillColor(red: 0.58, green: 0.08, blue: 0.14, alpha: 0.92)
            ctx.addPath(pillPath)
            ctx.fillPath()
            ctx.setStrokeColor(red: 0.96, green: 0.81, blue: 0.34, alpha: 0.95)
            ctx.setLineWidth(1.1)
            ctx.addPath(pillPath)
            ctx.strokePath()

            // Tiny pointer triangle under pill pointing toward bow
            let arrowX = max(pillRect.minX + 10.0, min(pillRect.maxX - 10.0, displayX))
            let arrow = CGMutablePath()
            arrow.move(to: CGPoint(x: arrowX - 3.2, y: pillRect.maxY - 0.5))
            arrow.addLine(to: CGPoint(x: arrowX + 3.2, y: pillRect.maxY - 0.5))
            arrow.addLine(to: CGPoint(x: arrowX, y: pillRect.maxY + 3.0))
            arrow.closeSubpath()
            ctx.setFillColor(red: 0.58, green: 0.08, blue: 0.14, alpha: 0.92)
            ctx.addPath(arrow)
            ctx.fillPath()

            ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
            ctx.textPosition = CGPoint(
                x: clampedCX - tl.width * 0.5,
                y: pillCY + (tl.ascent - tl.descent) * 0.5
            )
            CTLineDraw(tl.line, ctx)
            ctx.restoreGState()
        }

        // 2. Floating prize discovery / tap banner (raised cleanly above popping keepsake & star halo!)
        if controller.giftBannerTimer > 0, let bannerText = controller.giftBannerText, !bannerText.isEmpty {
            let isRare = controller.activeGiftPrize?.isSecretRare ?? false
            let fadeOut = min(1.0, controller.giftBannerTimer / 0.45)
            let fadeIn = min(1.0, max(0.25, (3.25 - controller.giftBannerTimer) / 0.18))
            let alpha = max(0, min(1.0, min(fadeIn, fadeOut)))
            let floatLift = min(1.0, max(0, (3.2 - controller.giftBannerTimer) / 3.2)) * 9.0

            let tl = cachedGiftTextLine(bannerText, style: isRare ? 2 : 1)
            let padX: CGFloat = 10.0
            let bannerW = min(stageRect.width - 14.0, tl.width + padX * 2.0)
            let bannerH: CGFloat = 22.0
            let clampedCX = max(stageRect.minX + bannerW * 0.5 + 7.0, min(stageRect.maxX - bannerW * 0.5 - 7.0, displayX))
            let bannerCY = max(stageRect.minY + 18.0, rawAnchor.y - 80.0 - floatLift)

            ctx.saveGState()
            ctx.setAlpha(alpha)
            let rect = CGRect(x: clampedCX - bannerW * 0.5, y: bannerCY - bannerH * 0.5, width: bannerW, height: bannerH)
            let path = CGPath(roundedRect: rect, cornerWidth: bannerH * 0.5, cornerHeight: bannerH * 0.5, transform: nil)

            ctx.saveGState()
            ctx.translateBy(x: 0, y: 1.6)
            ctx.setFillColor(red: 0, green: 0, blue: 0, alpha: 0.30)
            ctx.addPath(path)
            ctx.fillPath()
            ctx.restoreGState()

            if isRare {
                ctx.setFillColor(red: 0.24, green: 0.14, blue: 0.04, alpha: 0.94)
            } else {
                ctx.setFillColor(red: 0.18, green: 0.08, blue: 0.10, alpha: 0.92)
            }
            ctx.addPath(path)
            ctx.fillPath()
            ctx.setStrokeColor(red: 0.98, green: 0.82, blue: 0.34, alpha: isRare ? 1.0 : 0.90)
            ctx.setLineWidth(isRare ? 1.35 : 1.05)
            ctx.addPath(path)
            ctx.strokePath()

            ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
            ctx.textPosition = CGPoint(
                x: clampedCX - tl.width * 0.5,
                y: bannerCY + (tl.ascent - tl.descent) * 0.5
            )
            CTLineDraw(tl.line, ctx)
            ctx.restoreGState()
        }

        ctx.restoreGState()
    }

    private static func drawSkyEvent(in ctx: CGContext, event: ChristmasStageController.SkyEvent, phase: CGFloat) {
        let p = event.progress
        let edgeFade: CGFloat = min(1.0, min(p / 0.12, (1.0 - p) / 0.12))
        guard edgeFade > 0.01 else { return }

        let head = event.currentPoint
        let dir: CGFloat = event.movingRight ? 1.0 : -1.0

        ctx.saveGState()
        ctx.setAlpha(edgeFade)
        ctx.setLineCap(.round)

        switch event.kind {
        case .shootingStar:
            // Luminous ice-blue & gold comet tail
            let tailLen: CGFloat = 46.0
            let tailEnd = CGPoint(x: head.x - dir * tailLen, y: head.y - 6.0)
            let tailColors = [
                CGColor(colorSpace: rgbSpace, components: [1.00, 0.96, 0.78, 0.92])!,
                CGColor(colorSpace: rgbSpace, components: [0.64, 0.88, 1.00, 0.45])!,
                CGColor(colorSpace: rgbSpace, components: [0.55, 0.82, 1.00, 0.00])!
            ] as CFArray
            if let grad = CGGradient(colorsSpace: rgbSpace, colors: tailColors, locations: [0.0, 0.45, 1.0]) {
                ctx.saveGState()
                let tailBand = CGMutablePath()
                tailBand.move(to: CGPoint(x: head.x, y: head.y - 2.0))
                tailBand.addLine(to: CGPoint(x: head.x, y: head.y + 2.0))
                tailBand.addLine(to: tailEnd)
                tailBand.closeSubpath()
                ctx.addPath(tailBand)
                ctx.clip()
                ctx.drawLinearGradient(grad, start: head, end: tailEnd, options: [])
                ctx.restoreGState()
            }

            drawSoftGlow(in: ctx, center: head, radius: 10.5, r: 0.90, g: 0.96, b: 1.0, alpha: 0.72)
            drawFivePointStar(
                in: ctx,
                center: head,
                outerRadius: 4.8,
                innerRadius: 1.9,
                fill: (1.0, 0.97, 0.80, 1.0),
                stroke: (0.72, 0.90, 1.0, 0.85)
            )

        case .sleigh:
            // Dec 24-25 golden reindeer sleigh silhouette gliding across the winter sky
            // Shimmering stardust trail behind the sleigh
            for k in 0..<7 {
                let trailFrac = CGFloat(k + 1) / 7.0
                let sx = head.x - dir * (16.0 + trailFrac * 36.0)
                let sy = head.y + sin(phase * 5.0 + CGFloat(k) * 1.2) * 3.5 + trailFrac * 2.5
                let sr = (1.0 - trailFrac * 0.65) * 2.1
                ctx.setFillColor(red: 1.0, green: 0.90, blue: 0.46, alpha: (1.0 - trailFrac) * 0.82)
                ctx.fillEllipse(in: CGRect(x: sx - sr, y: sy - sr, width: sr * 2.0, height: sr * 2.0))
            }

            ctx.saveGState()
            ctx.translateBy(x: head.x, y: head.y)
            if !event.movingRight {
                ctx.scaleBy(x: -1, y: 1)
            }

            drawSoftGlow(in: ctx, center: .zero, radius: 18.0, r: 1.0, g: 0.86, b: 0.34, alpha: 0.34)

            // Golden sleigh runners & curved body
            ctx.setStrokeColor(red: 1.0, green: 0.86, blue: 0.34, alpha: 0.96)
            ctx.setFillColor(red: 0.98, green: 0.80, blue: 0.24, alpha: 0.96)
            ctx.setLineWidth(1.3)

            let runner = CGMutablePath()
            runner.move(to: CGPoint(x: -14.0, y: 5.5))
            runner.addLine(to: CGPoint(x: 0.0, y: 5.5))
            runner.addQuadCurve(to: CGPoint(x: 3.5, y: 2.0), control: CGPoint(x: 3.2, y: 5.5))
            ctx.addPath(runner)
            ctx.strokePath()

            let sleighBody = CGMutablePath()
            sleighBody.move(to: CGPoint(x: -12.5, y: 3.8))
            sleighBody.addLine(to: CGPoint(x: -13.5, y: -2.2))
            sleighBody.addQuadCurve(to: CGPoint(x: -7.5, y: -1.5), control: CGPoint(x: -10.5, y: -3.2))
            sleighBody.addLine(to: CGPoint(x: -3.0, y: -0.5))
            sleighBody.addQuadCurve(to: CGPoint(x: 1.5, y: -3.2), control: CGPoint(x: 0.4, y: -0.2))
            sleighBody.addLine(to: CGPoint(x: 0.5, y: 3.8))
            sleighBody.closeSubpath()
            ctx.addPath(sleighBody)
            ctx.fillPath()

            // Reins connecting sleigh to leaping golden reindeer
            ctx.setLineWidth(0.75)
            ctx.move(to: CGPoint(x: 1.0, y: -1.5))
            ctx.addQuadCurve(to: CGPoint(x: 10.5, y: -1.5), control: CGPoint(x: 5.8, y: 0.8))
            ctx.strokePath()

            // Leaping reindeer silhouette + tiny antlers & Rudolph nose glint
            let gallop = sin(phase * 9.0) * 1.4
            ctx.fillEllipse(in: CGRect(x: 9.0, y: -3.4, width: 7.4, height: 3.6))
            ctx.fillEllipse(in: CGRect(x: 15.0, y: -6.2, width: 3.8, height: 2.8))
            // Legs
            ctx.setLineWidth(1.1)
            ctx.move(to: CGPoint(x: 10.2, y: -0.5))
            ctx.addLine(to: CGPoint(x: 8.2, y: 3.5 - gallop))
            ctx.move(to: CGPoint(x: 15.2, y: -0.5))
            ctx.addLine(to: CGPoint(x: 18.2, y: 2.8 + gallop))
            // Antlers
            ctx.move(to: CGPoint(x: 16.4, y: -6.0))
            ctx.addLine(to: CGPoint(x: 15.4, y: -9.5))
            ctx.move(to: CGPoint(x: 15.9, y: -7.6))
            ctx.addLine(to: CGPoint(x: 17.6, y: -8.8))
            ctx.strokePath()

            // Bright ruby Rudolph nose sparkle
            ctx.setFillColor(red: 1.0, green: 0.30, blue: 0.32, alpha: 0.98)
            ctx.fillEllipse(in: CGRect(x: 18.2, y: -5.4, width: 1.8, height: 1.8))

            ctx.restoreGState()
        }

        ctx.restoreGState()
    }

    private static func drawSnowballArc(in ctx: CGContext, ball: ChristmasStageController.SnowballArc) {
        let pos = ball.currentPoint

        ctx.saveGState()
        // Frosty dotted motion trail behind snowball
        for step in 1...4 {
            let trailT = max(0, ball.progress - CGFloat(step) * 0.055)
            let tx = ball.start.x + (ball.end.x - ball.start.x) * trailT
            let ty = ball.start.y + (ball.end.y - ball.start.y) * trailT - sin(trailT * .pi) * ball.arcHeight
            let tr = max(1.2, 4.4 - CGFloat(step) * 0.8)
            ctx.setFillColor(red: 0.92, green: 0.97, blue: 1.0, alpha: 0.45 - CGFloat(step) * 0.08)
            ctx.fillEllipse(in: CGRect(x: tx - tr, y: ty - tr, width: tr * 2.0, height: tr * 2.0))
        }

        // Spinning plump snowball
        ctx.translateBy(x: pos.x, y: pos.y)
        ctx.rotate(by: ball.spin)

        let r: CGFloat = 6.2
        drawSoftGlow(in: ctx, center: .zero, radius: 10.5, r: 0.86, g: 0.94, b: 1.0, alpha: 0.42)
        ctx.setFillColor(red: 0.97, green: 0.99, blue: 1.0, alpha: 0.98)
        ctx.fillEllipse(in: CGRect(x: -r, y: -r, width: r * 2.0, height: r * 2.0))

        // Cool ice shadow crescent + crisp highlight
        ctx.setFillColor(red: 0.78, green: 0.88, blue: 0.98, alpha: 0.58)
        ctx.fillEllipse(in: CGRect(x: -r * 0.35, y: r * 0.05, width: r * 1.1, height: r * 0.78))
        ctx.setStrokeColor(red: 0.70, green: 0.82, blue: 0.95, alpha: 0.78)
        ctx.setLineWidth(0.95)
        ctx.strokeEllipse(in: CGRect(x: -r, y: -r, width: r * 2.0, height: r * 2.0))

        ctx.restoreGState()
    }

    private static let earmuffVelvetGradient: CGGradient? = CGGradient(
        colorsSpace: rgbSpace,
        colors: [
            CGColor(colorSpace: rgbSpace, components: [0.85, 0.16, 0.22, 1.0])!,
            CGColor(colorSpace: rgbSpace, components: [0.78, 0.12, 0.18, 1.0])!,
            CGColor(colorSpace: rgbSpace, components: [0.53, 0.06, 0.10, 1.0])!
        ] as CFArray,
        locations: [0.0, 0.46, 1.0]
    )

    // MARK: - 3. Sleeping Cozy Nordic Knit Blanket

    static func drawSleepingNordicBlanket(
        in ctx: CGContext,
        seatX: CGFloat,
        seatY: CGFloat,
        lieS: CGFloat,
        bodySquash: CGFloat,
        bodyTilt: CGFloat,
        coat: CatCoatTheme,
        headCenter: CGPoint? = nil
    ) {
        guard lieS > 0.55 else { return }
        let alpha = max(0, min(1.0, (lieS - 0.55) / 0.35))
        guard alpha > 0.005 else { return }

        let isWideCat = (coat == .exoticMimi || coat == .silverShaded)
        let halfW: CGFloat = isWideCat ? 48.0 : 41.5
        let chinGuardY: CGFloat = (headCenter?.y ?? (seatY - 20.0)) + (isWideCat ? 21.5 : 20.5)
        let centerDipY: CGFloat = max(seatY - 1.0, chinGuardY)
        let shoulderTopY: CGFloat = max(seatY - 6.0, centerDipY - 6.5)
        let bottomY: CGFloat = max(seatY + 17.0, centerDipY + 16.0)
        let midY: CGFloat = (centerDipY + bottomY) * 0.5

        // Convert key Y heights into blanket-local coords centered at (seatX + 1.5, midY)
        let localCenterDip = centerDipY - midY
        let localShoulderTop = shoulderTopY - midY
        let localBottom = bottomY - midY
        // Cubic Bezier control Y so B(0.5) hits localCenterDip cleanly underneath the chin
        let cuffCtrlY = localCenterDip + (localCenterDip - localShoulderTop) / 3.0

        ctx.saveGState()
        ctx.setAlpha(alpha)
        ctx.translateBy(x: seatX + 1.5, y: midY)
        ctx.rotate(by: bodyTilt * 0.35)
        ctx.scaleBy(x: 1.0, y: max(0.88, min(1.08, bodySquash)))
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        // Cozy draped blanket contour tucked strictly BELOW chin/muzzle in a concave U-curve
        let blanket = CGMutablePath()
        blanket.move(to: CGPoint(x: -halfW, y: localShoulderTop))
        blanket.addCurve(
            to: CGPoint(x: halfW, y: localShoulderTop),
            control1: CGPoint(x: -halfW * 0.42, y: cuffCtrlY),
            control2: CGPoint(x: halfW * 0.42, y: cuffCtrlY)
        )
        blanket.addCurve(
            to: CGPoint(x: halfW * 0.90, y: localBottom - 1.5),
            control1: CGPoint(x: halfW + 4.0, y: localShoulderTop + 5.0),
            control2: CGPoint(x: halfW + 2.5, y: localBottom - 5.5)
        )
        blanket.addCurve(
            to: CGPoint(x: -halfW * 0.90, y: localBottom - 1.5),
            control1: CGPoint(x: halfW * 0.38, y: localBottom + 3.0),
            control2: CGPoint(x: -halfW * 0.38, y: localBottom + 3.0)
        )
        blanket.addCurve(
            to: CGPoint(x: -halfW, y: localShoulderTop),
            control1: CGPoint(x: -(halfW + 2.5), y: localBottom - 5.5),
            control2: CGPoint(x: -(halfW + 4.0), y: localShoulderTop + 5.0)
        )
        blanket.closeSubpath()

        // Soft blanket shadow onto lower fur
        ctx.saveGState()
        ctx.translateBy(x: 0, y: 1.8)
        ctx.setFillColor(red: 0.08, green: 0.02, blue: 0.02, alpha: 0.22)
        ctx.addPath(blanket)
        ctx.fillPath()
        ctx.restoreGState()

        // Crimson knitted wool body with subtle cozy top-to-bottom shading
        ctx.saveGState()
        ctx.addPath(blanket)
        ctx.clip()

        let woolColors = [
            CGColor(colorSpace: rgbSpace, components: [0.80, 0.17, 0.23, 1.0])!,
            CGColor(colorSpace: rgbSpace, components: [0.62, 0.10, 0.16, 1.0])!
        ] as CFArray
        if let grad = CGGradient(colorsSpace: rgbSpace, colors: woolColors, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: 0, y: localShoulderTop),
                end: CGPoint(x: 0, y: localBottom + 3.0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        }

        // Cream Fair-Isle snowflake band curving neatly across the lower body
        let bandCenterY = (localCenterDip + localBottom) * 0.5 + 1.0
        let bandSideY = localShoulderTop + (localBottom - localShoulderTop) * 0.56
        let bandCtrlY = bandCenterY + (bandCenterY - bandSideY) / 3.0

        let bandPath = CGMutablePath()
        bandPath.move(to: CGPoint(x: -(halfW + 4.0), y: bandSideY))
        bandPath.addCurve(
            to: CGPoint(x: halfW + 4.0, y: bandSideY),
            control1: CGPoint(x: -halfW * 0.42, y: bandCtrlY),
            control2: CGPoint(x: halfW * 0.42, y: bandCtrlY)
        )
        ctx.setStrokeColor(red: 0.97, green: 0.94, blue: 0.87, alpha: 0.93)
        ctx.setLineWidth(7.6)
        ctx.addPath(bandPath)
        ctx.strokePath()

        // Pine-green stitched borders above & below the curved Fair-Isle band
        ctx.setStrokeColor(red: 0.12, green: 0.39, blue: 0.23, alpha: 0.94)
        ctx.setLineWidth(1.3)
        ctx.setLineDash(phase: 0, lengths: [2.6, 2.0])
        for dy: CGFloat in [-4.0, 4.0] {
            ctx.saveGState()
            ctx.translateBy(x: 0, y: dy)
            ctx.addPath(bandPath)
            ctx.strokePath()
            ctx.restoreGState()
        }
        ctx.setLineDash(phase: 0, lengths: [])

        // Tiny crimson Nordic snowflakes along the curved cream band
        let flakeXs: [CGFloat] = [-28.0, -14.0, 0.0, 14.0, 28.0]
        for sx in flakeXs {
            let frac = abs(sx) / max(1.0, halfW)
            let sy = bandCenterY + (bandSideY - bandCenterY) * (frac * frac)
            drawMiniSnowflakeGlyph(
                in: ctx,
                center: CGPoint(x: sx, y: sy),
                radius: 2.75,
                color: (0.72, 0.14, 0.20, 0.95),
                lineWidth: 0.95
            )
        }

        // Cream folded fleece top collar cuff hugging the concave U-curve right below chin
        ctx.setStrokeColor(red: 0.98, green: 0.95, blue: 0.89, alpha: 0.96)
        ctx.setLineWidth(4.0)
        ctx.move(to: CGPoint(x: -halfW, y: localShoulderTop))
        ctx.addCurve(
            to: CGPoint(x: halfW, y: localShoulderTop),
            control1: CGPoint(x: -halfW * 0.42, y: cuffCtrlY),
            control2: CGPoint(x: halfW * 0.42, y: cuffCtrlY)
        )
        ctx.strokePath()

        ctx.restoreGState()

        // Crisp blanket border
        ctx.setStrokeColor(red: 0.44, green: 0.07, blue: 0.11, alpha: 0.82)
        ctx.setLineWidth(1.15)
        ctx.addPath(blanket)
        ctx.strokePath()

        ctx.restoreGState()
    }

    // MARK: - 4. Yawn Winter Breath Vapor

    static func drawYawnWinterBreath(
        in ctx: CGContext,
        mouthOrigin: CGPoint,
        yawn: CGFloat,
        time: CGFloat
    ) {
        guard yawn > 0.18 else { return }
        let t = max(0, min(1.0, (yawn - 0.18) / 0.82))
        let alpha = sin(t * .pi) * 0.62
        guard alpha > 0.01 else { return }

        ctx.saveGState()
        let driftX = sin(time * 2.2) * 2.2
        let p1 = CGPoint(x: mouthOrigin.x + 3.0 + t * 5.0 + driftX * 0.5, y: mouthOrigin.y + 3.0 - t * 8.0)
        let p2 = CGPoint(x: mouthOrigin.x + 8.5 + t * 11.5 + driftX, y: mouthOrigin.y - 1.5 - t * 14.5)

        drawSoftGlow(in: ctx, center: p1, radius: 6.5 + t * 4.5, r: 0.96, g: 0.98, b: 1.0, alpha: alpha)
        drawSoftGlow(in: ctx, center: p2, radius: 8.5 + t * 6.5, r: 0.92, g: 0.97, b: 1.0, alpha: alpha * 0.78)
        ctx.restoreGState()
    }

    // MARK: - 5. Perched Nose Snowflake + Melting Droplets

    static func drawNoseSnowflake(in ctx: CGContext, nosePoint: CGPoint, progress: CGFloat) {
        guard progress > 0.01 && progress < 0.96 else { return }

        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        if progress < 0.68 {
            let fadeIn = min(1.0, progress / 0.14)
            let wobble: CGFloat = progress > 0.52 ? sin((progress - 0.52) * 48.0) * 0.18 : 0
            let scale = 0.78 + 0.22 * fadeIn
            ctx.translateBy(x: nosePoint.x, y: nosePoint.y - 1.2)
            ctx.rotate(by: wobble)
            ctx.scaleBy(x: scale, y: scale)
            ctx.setAlpha(fadeIn)

            // Soft glacial-blue ambient halo so the crystal reads vividly on BOTH white & dark muzzles
            drawSoftGlow(in: ctx, center: .zero, radius: 9.8, r: 0.22, g: 0.52, b: 0.86, alpha: 0.40)

            let armR: CGFloat = 6.9
            let crystal = CGMutablePath()
            for arm in 0..<6 {
                let ang = CGFloat(arm) * (.pi / 3.0)
                let ca = cos(ang)
                let sa = sin(ang)
                crystal.move(to: .zero)
                crystal.addLine(to: CGPoint(x: ca * armR, y: sa * armR))

                let bx = ca * (armR * 0.56)
                let by = sa * (armR * 0.56)
                let branchLen: CGFloat = 2.55
                for bSign: CGFloat in [-1, 1] {
                    let bAng = ang + bSign * 0.60
                    crystal.move(to: CGPoint(x: bx, y: by))
                    crystal.addLine(to: CGPoint(x: bx + cos(bAng) * branchLen, y: by + sin(bAng) * branchLen))
                }
            }

            // 1. Crisp glacial-blue contrast backing outline (#2B6CB0)
            ctx.setStrokeColor(red: 0.17, green: 0.42, blue: 0.69, alpha: 0.94)
            ctx.setLineWidth(2.75)
            ctx.addPath(crystal)
            ctx.strokePath()

            // 2. Luminous icy-blue crystal facets (#7CC4FA)
            ctx.setStrokeColor(red: 0.49, green: 0.77, blue: 0.98, alpha: 0.98)
            ctx.setLineWidth(1.55)
            ctx.addPath(crystal)
            ctx.strokePath()

            // 3. Crisp snow-white inner crystal core veins + central gem
            ctx.setStrokeColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.96)
            ctx.setLineWidth(0.75)
            ctx.addPath(crystal)
            ctx.strokePath()

            ctx.setFillColor(red: 0.17, green: 0.42, blue: 0.69, alpha: 0.92)
            ctx.fillEllipse(in: CGRect(x: -2.4, y: -2.4, width: 4.8, height: 4.8))
            ctx.setFillColor(red: 0.58, green: 0.84, blue: 1.0, alpha: 0.98)
            ctx.fillEllipse(in: CGRect(x: -1.8, y: -1.8, width: 3.6, height: 3.6))
            ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.98)
            ctx.fillEllipse(in: CGRect(x: -1.05, y: -1.05, width: 2.1, height: 2.1))
        } else if progress <= 0.95 {
            // 4 tiny melting glistening ice droplets drifting off the nose (with glacial-blue rim for white muzzles!)
            let u = (progress - 0.68) / 0.27
            let alpha = max(0, 1.0 - u)
            let drops: [(dx: CGFloat, dy: CGFloat, r: CGFloat)] = [
                (-4.0, 1.2, 1.60),
                (3.8, 0.6, 1.50),
                (-1.3, 4.2, 1.40),
                (2.1, 4.8, 1.30)
            ]
            for d in drops {
                let x = nosePoint.x + d.dx * (0.6 + u * 1.1)
                let y = nosePoint.y + d.dy + u * 8.5
                let rect = CGRect(x: x - d.r, y: y - d.r, width: d.r * 2.0, height: d.r * 2.0)
                ctx.setFillColor(red: 0.49, green: 0.77, blue: 0.98, alpha: 0.94 * alpha)
                ctx.fillEllipse(in: rect)
                ctx.setStrokeColor(red: 0.17, green: 0.42, blue: 0.69, alpha: 0.80 * alpha)
                ctx.setLineWidth(0.75)
                ctx.strokeEllipse(in: rect)
                ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.92 * alpha)
                ctx.fillEllipse(in: CGRect(x: x - d.r * 0.45, y: y - d.r * 0.55, width: d.r * 0.75, height: d.r * 0.75))
            }
        }
        ctx.restoreGState()
    }

    // MARK: - 6. Festive Earmuff Accents on Music Headphones

    static func drawFestiveEarmuffAccents(
        in ctx: CGContext,
        leftCup: (pt: CGPoint, z: CGFloat),
        rightCup: (pt: CGPoint, z: CGFloat),
        crownTop: CGPoint?,
        leftCtrl: CGPoint?,
        rightCtrl: CGPoint?,
        hasHat: Bool
    ) {
        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        // 1. Crimson velvet headband wrap + mini reindeer antlers + holly berry (when no hat is worn)
        if !hasHat, let crown = crownTop, let lc = leftCtrl, let rc = rightCtrl {
            let velvetBand = CGMutablePath()
            velvetBand.move(to: leftCup.pt)
            velvetBand.addQuadCurve(to: crown, control: lc)
            velvetBand.addQuadCurve(to: rightCup.pt, control: rc)

            ctx.setStrokeColor(red: 0.72, green: 0.12, blue: 0.18, alpha: 0.96)
            ctx.setLineWidth(6.2)
            ctx.addPath(velvetBand)
            ctx.strokePath()

            ctx.setStrokeColor(red: 0.94, green: 0.34, blue: 0.38, alpha: 0.65)
            ctx.setLineWidth(1.8)
            ctx.addPath(velvetBand)
            ctx.strokePath()

            // Miniature festive reindeer antlers perched on the velvet headband
            for sign: CGFloat in [-1, 1] {
                let base = CGPoint(x: crown.x + sign * 12.0, y: crown.y + 0.5)
                ctx.setStrokeColor(red: 0.54, green: 0.32, blue: 0.16, alpha: 0.98)
                ctx.setLineWidth(2.6)
                let antler = CGMutablePath()
                antler.move(to: base)
                antler.addQuadCurve(
                    to: CGPoint(x: base.x + sign * 8.5, y: base.y - 13.5),
                    control: CGPoint(x: base.x + sign * 6.5, y: base.y - 5.0)
                )
                // Two little tines
                antler.move(to: CGPoint(x: base.x + sign * 5.0, y: base.y - 6.5))
                antler.addLine(to: CGPoint(x: base.x + sign * 1.8, y: base.y - 11.2))
                antler.move(to: CGPoint(x: base.x + sign * 6.8, y: base.y - 10.0))
                antler.addLine(to: CGPoint(x: base.x + sign * 10.8, y: base.y - 9.2))
                ctx.addPath(antler)
                ctx.strokePath()
            }

            // Tiny holly sprig & ruby berries centered on headband crown
            drawHollySprig(in: ctx, center: CGPoint(x: crown.x, y: crown.y - 1.5), scale: 0.92)
        }

        // 2. Plush crimson-velvet earmuff domes + tight smooth snow-white shearling trim (clean Duo spacing!)
        for (cup, sign): ((pt: CGPoint, z: CGFloat), CGFloat) in [(leftCup, -1.0), (rightCup, 1.0)] {
            let depthScale = max(0.76, min(1.06, 0.92 + cup.z * 0.008))
            let rx: CGFloat = 4.9 * depthScale
            let ry: CGFloat = 9.5 * depthScale
            let puffCount = 12

            ctx.saveGState()
            ctx.translateBy(x: cup.pt.x + sign * 0.4, y: cup.pt.y)
            ctx.rotate(by: -sign * 0.08)

            // Tight, smooth snow-white shearling fleece trim hugging the inner earcup rim
            ctx.setFillColor(red: 0.91, green: 0.89, blue: 0.85, alpha: 0.95)
            for k in 0..<puffCount {
                let a = CGFloat(k) * (2.0 * .pi / CGFloat(puffCount))
                let px = cos(a) * rx - sign * 0.4
                let py = sin(a) * ry
                let pr: CGFloat = (1.85 + CGFloat(k % 2) * 0.30) * depthScale
                ctx.fillEllipse(in: CGRect(x: px - pr, y: py - pr, width: pr * 2.0, height: pr * 2.0))
            }
            ctx.setFillColor(red: 0.99, green: 0.98, blue: 0.96, alpha: 0.96)
            for k in 0..<puffCount {
                let a = CGFloat(k) * (2.0 * .pi / CGFloat(puffCount)) + 0.14
                let px = cos(a) * (rx * 0.95) - sign * 0.4
                let py = sin(a) * (ry * 0.95) - 0.35
                let pr: CGFloat = 1.75 * depthScale
                ctx.fillEllipse(in: CGRect(x: px - pr, y: py - pr, width: pr * 2.0, height: pr * 2.0))
            }

            // Plush crimson-velvet earmuff dome (#C81F2D -> #88101A) covering the outer shell
            let domeW: CGFloat = 9.2 * depthScale
            let domeH: CGFloat = 17.6 * depthScale
            let domeRect = CGRect(
                x: -domeW * 0.5 + sign * 1.1,
                y: -domeH * 0.5,
                width: domeW,
                height: domeH
            )
            let domePath = CGPath(roundedRect: domeRect, cornerWidth: domeW * 0.48, cornerHeight: domeW * 0.48, transform: nil)

            ctx.saveGState()
            ctx.addPath(domePath)
            ctx.clip()
            if let grad = earmuffVelvetGradient {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: domeRect.minX, y: domeRect.minY),
                    end: CGPoint(x: domeRect.maxX, y: domeRect.maxY),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
            } else {
                ctx.setFillColor(red: 0.78, green: 0.12, blue: 0.18, alpha: 1.0)
                ctx.fill(domeRect)
            }
            // Soft velvet upper sheen highlight
            ctx.setFillColor(red: 1.0, green: 0.74, blue: 0.76, alpha: 0.34)
            ctx.fillEllipse(in: CGRect(
                x: domeRect.minX + domeW * 0.16,
                y: domeRect.minY + domeH * 0.12,
                width: domeW * 0.44,
                height: domeH * 0.34
            ))
            ctx.restoreGState()

            // Crisp deep-crimson velvet rim + tiny ruby-gold top accent
            ctx.setStrokeColor(red: 0.42, green: 0.05, blue: 0.08, alpha: 0.88)
            ctx.setLineWidth(0.95)
            ctx.addPath(domePath)
            ctx.strokePath()

            ctx.setFillColor(red: 0.94, green: 0.76, blue: 0.30, alpha: 0.94)
            ctx.fillEllipse(in: CGRect(x: domeRect.midX - 1.35, y: domeRect.minY - 1.5, width: 2.7, height: 2.7))

            ctx.restoreGState()
        }

        ctx.restoreGState()
    }

    // MARK: - 7. Solo Festive Play Props (.ornamentBat & .giftUnwrap)

    static func drawSoloFestivePlayProps(
        in ctx: CGContext,
        physics: CatPhysics,
        coat: CatCoatTheme,
        headCenter: CGPoint
    ) {
        _ = coat
        switch physics.soloPlayKind {
        case .ornamentBat:
            drawOrnamentBatProp(in: ctx, physics: physics, headCenter: headCenter)
        case .giftUnwrap:
            drawGiftUnwrapProp(in: ctx, physics: physics)
        default:
            break
        }
    }

    private static func drawOrnamentBatProp(in ctx: CGContext, physics: CatPhysics, headCenter: CGPoint) {
        let p = physics.soloPlayProgress
        let fadeIn = min(1.0, p / 0.12)
        let fadeOut = min(1.0, (1.0 - p) / 0.14)
        let alpha = max(0, min(1, min(fadeIn, fadeOut)))
        guard alpha > 0.005 else { return }

        let anchorX: CGFloat = 184.0 + physics.soloSideSign * 16.0
        let anchorTop = CGPoint(x: anchorX, y: max(0, headCenter.y - 118.0))
        let cordLength: CGFloat = 96.0
        // Pendulum swing driven by playful paw bats
        let damping = max(0.25, 1.0 - p * 0.35)
        let angle = sin(physics.soloPlayElapsed * 4.4) * 0.42 * damping
        let baubleCenter = CGPoint(
            x: anchorTop.x + sin(angle) * cordLength,
            y: anchorTop.y + cos(angle) * cordLength
        )

        ctx.saveGState()
        ctx.setAlpha(alpha)
        ctx.setLineCap(.round)

        // Hanging golden cord
        ctx.setStrokeColor(red: 0.96, green: 0.80, blue: 0.32, alpha: 0.92)
        ctx.setLineWidth(1.35)
        ctx.move(to: anchorTop)
        ctx.addLine(to: baubleCenter)
        ctx.strokePath()

        // Swinging ruby-gold reflective glass bauble
        ctx.translateBy(x: baubleCenter.x, y: baubleCenter.y)
        ctx.rotate(by: -angle * 0.85)

        let r: CGFloat = 12.2
        drawSoftGlow(in: ctx, center: .zero, radius: 19.0, r: 0.98, g: 0.36, b: 0.34, alpha: 0.34)

        // Metallic gold crown cap & ring
        ctx.setStrokeColor(red: 0.98, green: 0.84, blue: 0.36, alpha: 0.96)
        ctx.setLineWidth(1.3)
        ctx.strokeEllipse(in: CGRect(x: -2.2, y: -r - 5.2, width: 4.4, height: 4.0))
        let capRect = CGRect(x: -3.8, y: -r - 2.0, width: 7.6, height: 4.0)
        ctx.setFillColor(red: 0.90, green: 0.72, blue: 0.24, alpha: 1.0)
        ctx.fill(capRect)

        // Glass sphere with radial ruby shading
        let ballRect = CGRect(x: -r, y: -r, width: r * 2.0, height: r * 2.0)
        ctx.saveGState()
        ctx.addEllipse(in: ballRect)
        ctx.clip()

        let rubyColors = [
            CGColor(colorSpace: rgbSpace, components: [1.00, 0.46, 0.48, 1.0])!,
            CGColor(colorSpace: rgbSpace, components: [0.84, 0.12, 0.20, 1.0])!,
            CGColor(colorSpace: rgbSpace, components: [0.46, 0.04, 0.10, 1.0])!
        ] as CFArray
        if let grad = CGGradient(colorsSpace: rgbSpace, colors: rubyColors, locations: [0.0, 0.56, 1.0]) {
            ctx.drawRadialGradient(
                grad,
                startCenter: CGPoint(x: -4.2, y: -4.6),
                startRadius: 1.0,
                endCenter: CGPoint(x: 1.5, y: 2.0),
                endRadius: r * 1.25,
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        }

        // Festive golden equatorial ribbon & star band
        ctx.setStrokeColor(red: 1.0, green: 0.86, blue: 0.38, alpha: 0.88)
        ctx.setLineWidth(2.4)
        ctx.move(to: CGPoint(x: -r - 1, y: -1.5))
        ctx.addQuadCurve(to: CGPoint(x: r + 1, y: -1.5), control: CGPoint(x: 0, y: 4.2))
        ctx.strokePath()

        // Bright glossy glass window catchlight
        ctx.setFillColor(red: 1.0, green: 0.97, blue: 0.96, alpha: 0.78)
        ctx.fillEllipse(in: CGRect(x: -6.8, y: -7.4, width: 4.8, height: 3.2))
        ctx.restoreGState()

        ctx.setStrokeColor(red: 0.48, green: 0.06, blue: 0.12, alpha: 0.85)
        ctx.setLineWidth(1.0)
        ctx.strokeEllipse(in: ballRect)

        ctx.restoreGState()
    }

    private static func drawGiftUnwrapProp(in ctx: CGContext, physics: CatPhysics) {
        let p = physics.soloPlayProgress
        let fadeIn = min(1.0, p / 0.10)
        let fadeOut = min(1.0, (1.0 - p) / 0.12)
        let alpha = max(0, min(1, min(fadeIn, fadeOut)))
        guard alpha > 0.005 else { return }

        let boxCenterX: CGFloat = (physics.soloSideSign < 0) ? 124.0 : 242.0
        let boxBaseY: CGFloat = 252.0
        let boxW: CGFloat = 28.0
        let boxH: CGFloat = 22.0
        let isOpened = p >= 0.48

        // Exciting wiggle right before popping open
        let wiggle: CGFloat = isOpened ? 0 : sin(p * 34.0) * 0.10 * min(1.0, p / 0.35)
        let bounceY: CGFloat = isOpened ? 0 : -abs(sin(p * 16.0)) * 3.0

        ctx.saveGState()
        ctx.setAlpha(alpha)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        // Desk shadow
        ctx.setFillColor(red: 0, green: 0, blue: 0, alpha: 0.22)
        ctx.fillEllipse(in: CGRect(x: boxCenterX - 16.0, y: boxBaseY - 2.5, width: 32.0, height: 6.5))

        // Box body
        ctx.saveGState()
        ctx.translateBy(x: boxCenterX, y: boxBaseY + bounceY)
        ctx.rotate(by: wiggle)

        let bodyRect = CGRect(x: -boxW * 0.5, y: -boxH, width: boxW, height: boxH)
        let bodyPath = CGPath(roundedRect: bodyRect, cornerWidth: 3.0, cornerHeight: 3.0, transform: nil)
        ctx.setFillColor(red: 0.78, green: 0.14, blue: 0.21, alpha: 1.0)
        ctx.addPath(bodyPath)
        ctx.fillPath()

        // Vertical & horizontal gold gift ribbon on box body
        ctx.setFillColor(red: 0.98, green: 0.82, blue: 0.30, alpha: 0.98)
        ctx.fill(CGRect(x: -2.4, y: -boxH, width: 4.8, height: boxH))
        ctx.fill(CGRect(x: -boxW * 0.5, y: -boxH * 0.52, width: boxW, height: 3.6))

        ctx.setStrokeColor(red: 0.46, green: 0.06, blue: 0.10, alpha: 0.85)
        ctx.setLineWidth(1.05)
        ctx.addPath(bodyPath)
        ctx.strokePath()

        // Lid: closed before 0.48, swung open joyfully after 0.48
        let openU = isOpened ? min(1.0, (p - 0.48) / 0.16) : 0.0
        let openEase = openU * openU * (3.0 - 2.0 * openU)

        ctx.saveGState()
        ctx.translateBy(x: -boxW * 0.5, y: -boxH)
        ctx.rotate(by: -openEase * 1.18)
        let lidRect = CGRect(x: -2.0, y: -6.2, width: boxW + 4.0, height: 6.8)
        let lidPath = CGPath(roundedRect: lidRect, cornerWidth: 2.2, cornerHeight: 2.2, transform: nil)
        ctx.setFillColor(red: 0.88, green: 0.18, blue: 0.25, alpha: 1.0)
        ctx.addPath(lidPath)
        ctx.fillPath()
        ctx.setFillColor(red: 0.99, green: 0.84, blue: 0.34, alpha: 0.98)
        ctx.fill(CGRect(x: boxW * 0.5 - 2.4, y: -6.2, width: 4.8, height: 6.8))
        ctx.setStrokeColor(red: 0.48, green: 0.07, blue: 0.11, alpha: 0.85)
        ctx.setLineWidth(1.0)
        ctx.addPath(lidPath)
        ctx.strokePath()

        // Ribbon bow loops atop lid
        ctx.setStrokeColor(red: 0.99, green: 0.84, blue: 0.32, alpha: 0.98)
        ctx.setLineWidth(2.0)
        ctx.strokeEllipse(in: CGRect(x: boxW * 0.5 - 6.8, y: -11.2, width: 6.2, height: 5.0))
        ctx.strokeEllipse(in: CGRect(x: boxW * 0.5 + 0.6, y: -11.2, width: 6.2, height: 5.0))
        ctx.restoreGState()

        ctx.restoreGState()

        // Popped-open burst sparkles, hearts, and floating glowing prize icon!
        if isOpened {
            let burstU = min(1.0, (p - 0.48) / 0.52)
            let rise = 1.0 - pow(1.0 - min(1.0, burstU * 1.55), 3.0)
            let prizeCenter = CGPoint(
                x: boxCenterX,
                y: boxBaseY - boxH - 12.0 - rise * 26.0 + sin(physics.soloPlayElapsed * 5.0) * 2.2
            )

            // Warm golden celebration aura behind prize
            drawSoftGlow(in: ctx, center: prizeCenter, radius: 18.0, r: 1.0, g: 0.88, b: 0.42, alpha: 0.55)

            // Radiating snow sparkles & tiny festive hearts
            let sparkAlpha = max(0, 1.0 - burstU * 1.15)
            if sparkAlpha > 0.02 {
                let rays: [(dx: CGFloat, dy: CGFloat, isHeart: Bool)] = [
                    (-22, -26, true),
                    (22, -28, true),
                    (-26, -8, false),
                    (26, -10, false),
                    (0, -38, false)
                ]
                for r in rays {
                    let sx = boxCenterX + r.dx * (0.35 + burstU * 0.85)
                    let sy = boxBaseY - boxH + r.dy * (0.35 + burstU * 0.85)
                    if r.isHeart {
                        drawMiniHeart(in: ctx, center: CGPoint(x: sx, y: sy), size: 3.4, alpha: sparkAlpha)
                    } else {
                        drawMiniSnowflakeGlyph(
                            in: ctx,
                            center: CGPoint(x: sx, y: sy),
                            radius: 3.4,
                            color: (1.0, 0.96, 0.78, sparkAlpha),
                            lineWidth: 1.0
                        )
                    }
                }
            }

            drawGiftPrizeIcon(in: ctx, prize: physics.giftPrizeKind, center: prizeCenter)
        }

        ctx.restoreGState()
    }

    private static func drawGiftPrizeIcon(
        in ctx: CGContext,
        prize: ChristmasGiftPrize,
        center: CGPoint,
        haloPhase: CGFloat = 0
    ) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        switch prize {
        case .tunaCan:
            // 1. Festive red-and-gold ring-pull gourmet tuna can with fish emblem & metallic rim highlight
            let canRect = CGRect(x: -10.5, y: -5.0, width: 21.0, height: 12.2)
            let canPath = CGPath(roundedRect: canRect, cornerWidth: 3.4, cornerHeight: 3.4, transform: nil)
            ctx.saveGState()
            ctx.addPath(canPath)
            ctx.clip()
            let canColors = [
                CGColor(colorSpace: rgbSpace, components: [0.92, 0.20, 0.26, 1.0])!,
                CGColor(colorSpace: rgbSpace, components: [0.76, 0.11, 0.17, 1.0])!,
                CGColor(colorSpace: rgbSpace, components: [0.58, 0.07, 0.12, 1.0])!
            ] as CFArray
            if let grad = CGGradient(colorsSpace: rgbSpace, colors: canColors, locations: [0.0, 0.55, 1.0]) {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: canRect.minX, y: 0),
                    end: CGPoint(x: canRect.maxX, y: 0),
                    options: []
                )
            }
            // Gold trim stripes top & bottom of label
            ctx.setFillColor(red: 0.96, green: 0.80, blue: 0.30, alpha: 0.98)
            ctx.fill(CGRect(x: canRect.minX, y: canRect.minY + 1.4, width: canRect.width, height: 1.5))
            ctx.fill(CGRect(x: canRect.minX, y: canRect.maxY - 2.6, width: canRect.width, height: 1.5))
            // Glossy vertical sheen
            ctx.setFillColor(red: 1.0, green: 0.92, blue: 0.92, alpha: 0.22)
            ctx.fill(CGRect(x: -7.5, y: canRect.minY, width: 3.2, height: canRect.height))
            ctx.restoreGState()

            ctx.setStrokeColor(red: 0.42, green: 0.05, blue: 0.09, alpha: 0.88)
            ctx.setLineWidth(0.95)
            ctx.addPath(canPath)
            ctx.strokePath()

            // Brushed metallic silver top lid + crisp pull-tab ring
            let lidRect = CGRect(x: -10.5, y: -7.8, width: 21.0, height: 5.4)
            ctx.setFillColor(red: 0.88, green: 0.91, blue: 0.95, alpha: 1.0)
            ctx.fillEllipse(in: lidRect)
            ctx.setStrokeColor(red: 0.54, green: 0.60, blue: 0.68, alpha: 0.95)
            ctx.setLineWidth(0.95)
            ctx.strokeEllipse(in: lidRect)
            // Inner lid highlight arc
            ctx.setStrokeColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.78)
            ctx.setLineWidth(0.85)
            ctx.strokeEllipse(in: lidRect.insetBy(dx: 2.2, dy: 1.1))
            // Ring-pull tab popped slightly up
            ctx.setStrokeColor(red: 0.78, green: 0.83, blue: 0.88, alpha: 1.0)
            ctx.setLineWidth(1.35)
            ctx.strokeEllipse(in: CGRect(x: 1.6, y: -10.2, width: 5.2, height: 4.0))
            ctx.setFillColor(red: 0.60, green: 0.66, blue: 0.72, alpha: 1.0)
            ctx.fillEllipse(in: CGRect(x: -0.6, y: -6.2, width: 2.2, height: 1.6))

            // Golden gourmet fish emblem centered on label
            ctx.setFillColor(red: 1.0, green: 0.88, blue: 0.40, alpha: 1.0)
            ctx.fillEllipse(in: CGRect(x: -4.8, y: -0.9, width: 7.4, height: 4.0))
            let tail = CGMutablePath()
            tail.move(to: CGPoint(x: 2.0, y: 1.1))
            tail.addLine(to: CGPoint(x: 5.2, y: -1.1))
            tail.addLine(to: CGPoint(x: 5.2, y: 3.3))
            tail.closeSubpath()
            ctx.addPath(tail)
            ctx.fillPath()
            ctx.setFillColor(red: 0.56, green: 0.08, blue: 0.12, alpha: 1.0)
            ctx.fillEllipse(in: CGRect(x: -3.2, y: 0.4, width: 1.2, height: 1.2))

        case .windupSnowman:
            // 2. Plump snowman with crimson scarf, carrot nose, coal smile & golden wind-up key
            // Golden butterfly wind-up key on its back (right side)
            ctx.setStrokeColor(red: 0.86, green: 0.64, blue: 0.16, alpha: 1.0)
            ctx.setLineWidth(1.55)
            ctx.move(to: CGPoint(x: 5.2, y: 2.6))
            ctx.addLine(to: CGPoint(x: 8.2, y: 2.6))
            ctx.strokePath()
            ctx.setStrokeColor(red: 0.98, green: 0.82, blue: 0.30, alpha: 1.0)
            ctx.setLineWidth(1.45)
            ctx.strokeEllipse(in: CGRect(x: 7.4, y: -0.6, width: 4.4, height: 3.2))
            ctx.strokeEllipse(in: CGRect(x: 7.4, y: 2.6, width: 4.4, height: 3.2))

            // Plump lower & upper snowballs with cool ice rim shading
            let lowerRect = CGRect(x: -7.4, y: -1.2, width: 14.8, height: 11.4)
            let headRect = CGRect(x: -5.6, y: -9.4, width: 11.2, height: 9.4)
            ctx.setFillColor(red: 0.98, green: 0.99, blue: 1.0, alpha: 1.0)
            ctx.fillEllipse(in: lowerRect)
            ctx.setFillColor(red: 0.86, green: 0.92, blue: 0.98, alpha: 0.48)
            ctx.fillEllipse(in: CGRect(x: -4.2, y: 3.4, width: 10.6, height: 6.2))
            ctx.setFillColor(red: 0.98, green: 0.99, blue: 1.0, alpha: 1.0)
            ctx.fillEllipse(in: headRect)

            ctx.setStrokeColor(red: 0.68, green: 0.78, blue: 0.88, alpha: 0.95)
            ctx.setLineWidth(0.95)
            ctx.strokeEllipse(in: lowerRect)
            ctx.strokeEllipse(in: headRect)

            // Tiny cozy crimson scarf + hanging scarf tail
            let scarfPath = CGPath(roundedRect: CGRect(x: -5.4, y: -1.6, width: 10.8, height: 2.8), cornerWidth: 1.2, cornerHeight: 1.2, transform: nil)
            ctx.setFillColor(red: 0.88, green: 0.16, blue: 0.22, alpha: 1.0)
            ctx.addPath(scarfPath)
            ctx.fillPath()
            let scarfTail = CGPath(roundedRect: CGRect(x: -4.4, y: 0.6, width: 2.6, height: 4.8), cornerWidth: 1.0, cornerHeight: 1.0, transform: nil)
            ctx.addPath(scarfTail)
            ctx.fillPath()
            ctx.setFillColor(red: 0.98, green: 0.84, blue: 0.34, alpha: 0.95)
            ctx.fill(CGRect(x: -4.4, y: 4.1, width: 2.6, height: 0.9))

            // Coal buttons on tummy
            ctx.setFillColor(red: 0.18, green: 0.20, blue: 0.24, alpha: 1.0)
            ctx.fillEllipse(in: CGRect(x: -0.9, y: 2.6, width: 1.8, height: 1.8))
            ctx.fillEllipse(in: CGRect(x: -0.9, y: 5.8, width: 1.8, height: 1.8))

            // Coal eyes + smiling coal dots
            ctx.fillEllipse(in: CGRect(x: -2.9, y: -6.8, width: 1.6, height: 1.6))
            ctx.fillEllipse(in: CGRect(x: 1.3, y: -6.8, width: 1.6, height: 1.6))
            for (sx, sy): (CGFloat, CGFloat) in [(-2.1, -3.2), (-0.7, -2.5), (0.8, -2.5), (2.2, -3.2)] {
                ctx.fillEllipse(in: CGRect(x: sx - 0.55, y: sy - 0.55, width: 1.1, height: 1.1))
            }

            // Bright orange carrot nose triangle
            let carrot = CGMutablePath()
            carrot.move(to: CGPoint(x: -0.4, y: -5.4))
            carrot.addLine(to: CGPoint(x: 3.8, y: -4.5))
            carrot.addLine(to: CGPoint(x: -0.4, y: -3.6))
            carrot.closeSubpath()
            ctx.setFillColor(red: 0.98, green: 0.50, blue: 0.12, alpha: 1.0)
            ctx.addPath(carrot)
            ctx.fillPath()

        case .gingerbreadCat:
            // 3. Warm toasted gingerbread cat cookie with white royal-icing contour & red bow tie
            let cookieOutline = CGMutablePath()
            cookieOutline.move(to: CGPoint(x: -6.8, y: -5.8))
            cookieOutline.addLine(to: CGPoint(x: -8.6, y: -11.0))
            cookieOutline.addLine(to: CGPoint(x: -2.8, y: -7.6))
            cookieOutline.addQuadCurve(to: CGPoint(x: 2.8, y: -7.6), control: CGPoint(x: 0, y: -8.4))
            cookieOutline.addLine(to: CGPoint(x: 8.6, y: -11.0))
            cookieOutline.addLine(to: CGPoint(x: 6.8, y: -5.8))
            cookieOutline.addCurve(to: CGPoint(x: 8.6, y: 2.8), control1: CGPoint(x: 10.2, y: -3.2), control2: CGPoint(x: 10.2, y: 0.2))
            cookieOutline.addCurve(to: CGPoint(x: 0, y: 8.6), control1: CGPoint(x: 6.6, y: 7.4), control2: CGPoint(x: 3.4, y: 8.6))
            cookieOutline.addCurve(to: CGPoint(x: -8.6, y: 2.8), control1: CGPoint(x: -3.4, y: 8.6), control2: CGPoint(x: -6.6, y: 7.4))
            cookieOutline.addCurve(to: CGPoint(x: -6.8, y: -5.8), control1: CGPoint(x: -10.2, y: 0.2), control2: CGPoint(x: -10.2, y: -3.2))
            cookieOutline.closeSubpath()

            // Toasted warm cookie gradient
            ctx.saveGState()
            ctx.addPath(cookieOutline)
            ctx.clip()
            let gColors = [
                CGColor(colorSpace: rgbSpace, components: [0.80, 0.50, 0.24, 1.0])!,
                CGColor(colorSpace: rgbSpace, components: [0.66, 0.37, 0.16, 1.0])!
            ] as CFArray
            if let grad = CGGradient(colorsSpace: rgbSpace, colors: gColors, locations: [0.0, 1.0]) {
                ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: -11), end: CGPoint(x: 0, y: 9), options: [])
            }
            ctx.restoreGState()

            // Crisp piped white royal-icing edge contour
            ctx.setStrokeColor(red: 0.99, green: 0.97, blue: 0.92, alpha: 0.96)
            ctx.setLineWidth(1.45)
            ctx.addPath(cookieOutline)
            ctx.strokePath()

            // Piped icing eyes, rosy blush & happy cat "w" smile
            ctx.setFillColor(red: 0.99, green: 0.98, blue: 0.96, alpha: 1.0)
            ctx.fillEllipse(in: CGRect(x: -4.6, y: -3.2, width: 2.3, height: 2.3))
            ctx.fillEllipse(in: CGRect(x: 2.3, y: -3.2, width: 2.3, height: 2.3))
            ctx.setFillColor(red: 0.96, green: 0.52, blue: 0.56, alpha: 0.72)
            ctx.fillEllipse(in: CGRect(x: -6.8, y: -0.6, width: 2.6, height: 1.6))
            ctx.fillEllipse(in: CGRect(x: 4.2, y: -0.6, width: 2.6, height: 1.6))
            ctx.setStrokeColor(red: 0.99, green: 0.97, blue: 0.93, alpha: 0.98)
            ctx.setLineWidth(1.15)
            ctx.move(to: CGPoint(x: -2.4, y: 1.2))
            ctx.addQuadCurve(to: CGPoint(x: 0, y: 1.4), control: CGPoint(x: -1.2, y: 2.8))
            ctx.addQuadCurve(to: CGPoint(x: 2.4, y: 1.2), control: CGPoint(x: 1.2, y: 2.8))
            ctx.strokePath()

            // Festive crimson icing bow tie at chin
            let bowL = CGMutablePath()
            bowL.move(to: CGPoint(x: 0, y: 6.4))
            bowL.addLine(to: CGPoint(x: -4.2, y: 4.4))
            bowL.addLine(to: CGPoint(x: -4.2, y: 8.4))
            bowL.closeSubpath()
            let bowR = CGMutablePath()
            bowR.move(to: CGPoint(x: 0, y: 6.4))
            bowR.addLine(to: CGPoint(x: 4.2, y: 4.4))
            bowR.addLine(to: CGPoint(x: 4.2, y: 8.4))
            bowR.closeSubpath()
            ctx.setFillColor(red: 0.88, green: 0.16, blue: 0.24, alpha: 1.0)
            ctx.addPath(bowL)
            ctx.addPath(bowR)
            ctx.fillPath()
            ctx.setFillColor(red: 0.98, green: 0.84, blue: 0.34, alpha: 1.0)
            ctx.fillEllipse(in: CGRect(x: -1.3, y: 5.1, width: 2.6, height: 2.6))

        case .candyCane:
            // 4. Glossy swirled red-and-white peppermint candy cane with tiny holly sprig
            ctx.saveGState()
            ctx.rotate(by: -0.14)
            let cane = CGMutablePath()
            cane.move(to: CGPoint(x: -2.6, y: 9.8))
            cane.addLine(to: CGPoint(x: -2.6, y: -4.4))
            cane.addArc(center: CGPoint(x: 2.2, y: -4.4), radius: 4.8, startAngle: .pi, endAngle: 0.08, clockwise: false)

            // Crisp dark outline + creamy white sugar base
            ctx.setStrokeColor(red: 0.56, green: 0.12, blue: 0.16, alpha: 0.45)
            ctx.setLineWidth(6.4)
            ctx.addPath(cane)
            ctx.strokePath()
            ctx.setStrokeColor(red: 0.99, green: 0.98, blue: 0.97, alpha: 1.0)
            ctx.setLineWidth(5.0)
            ctx.addPath(cane)
            ctx.strokePath()

            // Peppermint ruby swirl stripes
            ctx.setStrokeColor(red: 0.90, green: 0.14, blue: 0.21, alpha: 0.98)
            ctx.setLineWidth(4.4)
            ctx.setLineDash(phase: 0.8, lengths: [3.2, 3.3])
            ctx.addPath(cane)
            ctx.strokePath()
            ctx.setLineDash(phase: 0, lengths: [])

            // Glossy sugar catchlight along outer edge
            ctx.setStrokeColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.62)
            ctx.setLineWidth(1.15)
            ctx.move(to: CGPoint(x: -3.8, y: 8.2))
            ctx.addLine(to: CGPoint(x: -3.8, y: -4.2))
            ctx.strokePath()

            // Festive holly sprig & berries tied at the crook
            drawHollySprig(in: ctx, center: CGPoint(x: -2.4, y: -0.6), scale: 0.72)
            ctx.restoreGState()

        case .snowGlobe:
            // 5. Crystal glass dome on walnut pedestal with snow-dusted pine tree & floating snow specks
            let globeRect = CGRect(x: -9.2, y: -10.4, width: 18.4, height: 16.4)
            ctx.saveGState()
            ctx.addEllipse(in: globeRect)
            ctx.clip()
            // Deep twilight crystal gradient inside dome
            let domeColors = [
                CGColor(colorSpace: rgbSpace, components: [0.34, 0.58, 0.82, 0.92])!,
                CGColor(colorSpace: rgbSpace, components: [0.64, 0.84, 0.96, 0.92])!,
                CGColor(colorSpace: rgbSpace, components: [0.92, 0.97, 1.00, 0.96])!
            ] as CFArray
            if let grad = CGGradient(colorsSpace: rgbSpace, colors: domeColors, locations: [0.0, 0.68, 1.0]) {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: 0, y: globeRect.minY),
                    end: CGPoint(x: 0, y: globeRect.maxY),
                    options: []
                )
            }
            // Snow drift floor inside globe
            ctx.setFillColor(red: 0.98, green: 0.99, blue: 1.0, alpha: 1.0)
            ctx.fillEllipse(in: CGRect(x: -9.5, y: 2.2, width: 19.0, height: 6.0))
            // Mini 2-tier snow-dusted pine tree inside globe
            for (topY, botY, hw): (CGFloat, CGFloat, CGFloat) in [(-3.4, 3.2, 4.8), (-7.2, -1.2, 3.4)] {
                let tier = CGMutablePath()
                tier.move(to: CGPoint(x: 0, y: topY))
                tier.addLine(to: CGPoint(x: hw, y: botY))
                tier.addLine(to: CGPoint(x: -hw, y: botY))
                tier.closeSubpath()
                ctx.setFillColor(red: 0.13, green: 0.48, blue: 0.27, alpha: 1.0)
                ctx.addPath(tier)
                ctx.fillPath()
            }
            // Tiny golden tree topper star
            ctx.setFillColor(red: 1.0, green: 0.88, blue: 0.34, alpha: 1.0)
            ctx.fillEllipse(in: CGRect(x: -1.1, y: -8.3, width: 2.2, height: 2.2))
            // Floating snow specks inside crystal dome
            let drift = sin(haloPhase * 2.0) * 0.9
            ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.95)
            for (sx, sy, r): (CGFloat, CGFloat, CGFloat) in [
                (-5.2, -5.6 + drift, 1.0), (5.0, -4.4 - drift, 1.1),
                (-4.0, -0.6 - drift * 0.6, 0.9), (4.6, 0.2 + drift * 0.6, 0.95),
                (-1.2, -8.8, 0.8)
            ] {
                ctx.fillEllipse(in: CGRect(x: sx - r, y: sy - r, width: r * 2.0, height: r * 2.0))
            }
            ctx.restoreGState()

            // Glossy curved crystal highlight & glass rim
            ctx.setStrokeColor(red: 0.96, green: 0.99, blue: 1.0, alpha: 0.95)
            ctx.setLineWidth(1.25)
            ctx.strokeEllipse(in: globeRect)
            ctx.setStrokeColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.72)
            ctx.setLineWidth(1.4)
            let shine = CGMutablePath()
            shine.addArc(center: CGPoint(x: 0, y: -2.2), radius: 6.8, startAngle: .pi * 1.12, endAngle: .pi * 1.44, clockwise: false)
            ctx.addPath(shine)
            ctx.strokePath()

            // Walnut wooden pedestal + golden plaque
            let baseRect = CGRect(x: -7.4, y: 4.4, width: 14.8, height: 5.2)
            let basePath = CGPath(roundedRect: baseRect, cornerWidth: 1.8, cornerHeight: 1.8, transform: nil)
            ctx.setFillColor(red: 0.48, green: 0.23, blue: 0.12, alpha: 1.0)
            ctx.addPath(basePath)
            ctx.fillPath()
            ctx.setStrokeColor(red: 0.28, green: 0.12, blue: 0.06, alpha: 0.85)
            ctx.setLineWidth(0.85)
            ctx.addPath(basePath)
            ctx.strokePath()
            ctx.setFillColor(red: 0.96, green: 0.80, blue: 0.30, alpha: 1.0)
            ctx.fill(CGRect(x: -3.2, y: 6.1, width: 6.4, height: 1.8))

        case .goldenLuckyCat:
            // 6. Secret Rare: Radiant gleaming gold Maneki-neko beckoning cat with raised paw,
            // red collar, gold koban coin & subtle rotating star halo!
            ctx.saveGState()
            ctx.translateBy(x: 0, y: -1.0)
            ctx.rotate(by: haloPhase)
            drawFivePointStar(
                in: ctx,
                center: .zero,
                outerRadius: 13.8,
                innerRadius: 6.8,
                fill: (1.0, 0.93, 0.46, 0.34),
                stroke: (1.0, 0.84, 0.24, 0.62)
            )
            ctx.restoreGState()

            // Raised beckoning right paw (waving gently when awake!)
            let beckon = sin(haloPhase * 4.5) * 0.12
            ctx.saveGState()
            ctx.translateBy(x: 6.4, y: -1.5)
            ctx.rotate(by: -0.35 + beckon)
            let pawRect = CGRect(x: -2.4, y: -7.2, width: 4.8, height: 8.2)
            let pawPath = CGPath(roundedRect: pawRect, cornerWidth: 2.3, cornerHeight: 2.3, transform: nil)
            ctx.setFillColor(red: 1.0, green: 0.85, blue: 0.28, alpha: 1.0)
            ctx.addPath(pawPath)
            ctx.fillPath()
            ctx.setStrokeColor(red: 0.74, green: 0.48, blue: 0.07, alpha: 0.92)
            ctx.setLineWidth(0.95)
            ctx.addPath(pawPath)
            ctx.strokePath()
            ctx.restoreGState()

            // Pointed golden ears with soft sakura inner ears
            for sign: CGFloat in [-1, 1] {
                let ear = CGMutablePath()
                ear.move(to: CGPoint(x: sign * 2.0, y: -6.8))
                ear.addLine(to: CGPoint(x: sign * 7.2, y: -11.4))
                ear.addLine(to: CGPoint(x: sign * 7.4, y: -4.2))
                ear.closeSubpath()
                ctx.setFillColor(red: 0.98, green: 0.80, blue: 0.24, alpha: 1.0)
                ctx.addPath(ear)
                ctx.fillPath()
                ctx.setStrokeColor(red: 0.74, green: 0.48, blue: 0.08, alpha: 0.92)
                ctx.setLineWidth(0.9)
                ctx.addPath(ear)
                ctx.strokePath()

                let inner = CGMutablePath()
                inner.move(to: CGPoint(x: sign * 3.4, y: -6.6))
                inner.addLine(to: CGPoint(x: sign * 6.2, y: -9.5))
                inner.addLine(to: CGPoint(x: sign * 6.2, y: -5.3))
                inner.closeSubpath()
                ctx.setFillColor(red: 0.96, green: 0.56, blue: 0.58, alpha: 0.85)
                ctx.addPath(inner)
                ctx.fillPath()
            }

            // Radiant gleaming metallic gold body & head silhouette
            let bodyRect = CGRect(x: -8.2, y: -7.6, width: 16.4, height: 16.4)
            ctx.saveGState()
            ctx.addEllipse(in: bodyRect)
            ctx.clip()
            let goldColors = [
                CGColor(colorSpace: rgbSpace, components: [1.00, 0.95, 0.58, 1.0])!,
                CGColor(colorSpace: rgbSpace, components: [0.98, 0.80, 0.24, 1.0])!,
                CGColor(colorSpace: rgbSpace, components: [0.82, 0.56, 0.08, 1.0])!
            ] as CFArray
            if let grad = CGGradient(colorsSpace: rgbSpace, colors: goldColors, locations: [0.0, 0.52, 1.0]) {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: -6, y: -8),
                    end: CGPoint(x: 6, y: 9),
                    options: []
                )
            }
            ctx.restoreGState()

            ctx.setStrokeColor(red: 0.72, green: 0.46, blue: 0.06, alpha: 0.95)
            ctx.setLineWidth(1.1)
            ctx.strokeEllipse(in: bodyRect)

            // Happy upturned arc eyes + cute whisker smile
            ctx.setStrokeColor(red: 0.36, green: 0.20, blue: 0.04, alpha: 0.95)
            ctx.setLineWidth(1.15)
            for sign: CGFloat in [-1, 1] {
                ctx.move(to: CGPoint(x: sign * 1.6, y: -2.8))
                ctx.addQuadCurve(to: CGPoint(x: sign * 4.8, y: -2.8), control: CGPoint(x: sign * 3.2, y: -4.8))
            }
            ctx.strokePath()
            // Rosy cheeks
            ctx.setFillColor(red: 0.96, green: 0.44, blue: 0.42, alpha: 0.55)
            ctx.fillEllipse(in: CGRect(x: -6.4, y: -1.4, width: 2.2, height: 1.4))
            ctx.fillEllipse(in: CGRect(x: 4.2, y: -1.4, width: 2.2, height: 1.4))

            // Crimson collar with golden bell
            let collar = CGPath(roundedRect: CGRect(x: -6.4, y: 0.8, width: 12.8, height: 2.4), cornerWidth: 1.0, cornerHeight: 1.0, transform: nil)
            ctx.setFillColor(red: 0.88, green: 0.14, blue: 0.20, alpha: 1.0)
            ctx.addPath(collar)
            ctx.fillPath()

            // Gleaming gold oval Koban coin held on chest
            let kobanRect = CGRect(x: -3.0, y: 2.6, width: 6.0, height: 6.2)
            ctx.setFillColor(red: 1.0, green: 0.94, blue: 0.54, alpha: 1.0)
            ctx.fillEllipse(in: kobanRect)
            ctx.setStrokeColor(red: 0.72, green: 0.48, blue: 0.06, alpha: 0.95)
            ctx.setLineWidth(0.9)
            ctx.strokeEllipse(in: kobanRect)
            // Tiny golden coin center mark
            ctx.setStrokeColor(red: 0.76, green: 0.50, blue: 0.08, alpha: 0.9)
            ctx.setLineWidth(0.8)
            ctx.move(to: CGPoint(x: -1.2, y: 5.7))
            ctx.addLine(to: CGPoint(x: 1.2, y: 5.7))
            ctx.move(to: CGPoint(x: 0, y: 4.4))
            ctx.addLine(to: CGPoint(x: 0, y: 7.0))
            ctx.strokePath()
        }

        ctx.restoreGState()
    }

    // MARK: - Shared Pure CoreGraphics Primitives

    private static func drawSoftGlow(
        in ctx: CGContext,
        center: CGPoint,
        radius: CGFloat,
        r: CGFloat,
        g: CGFloat,
        b: CGFloat,
        alpha: CGFloat
    ) {
        guard alpha > 0.005, radius > 0.5 else { return }
        let colors = [
            CGColor(colorSpace: rgbSpace, components: [r, g, b, alpha])!,
            CGColor(colorSpace: rgbSpace, components: [r, g, b, 0.0])!
        ] as CFArray
        guard let grad = CGGradient(colorsSpace: rgbSpace, colors: colors, locations: [0.0, 1.0]) else { return }
        ctx.drawRadialGradient(grad, startCenter: center, startRadius: 0.0, endCenter: center, endRadius: radius, options: [])
    }

    private static func drawFivePointStar(
        in ctx: CGContext,
        center: CGPoint,
        outerRadius: CGFloat,
        innerRadius: CGFloat,
        fill: (CGFloat, CGFloat, CGFloat, CGFloat),
        stroke: (CGFloat, CGFloat, CGFloat, CGFloat)
    ) {
        let path = CGMutablePath()
        for i in 0..<10 {
            let angle = -.pi * 0.5 + CGFloat(i) * (.pi / 5.0)
            let radius = (i % 2 == 0) ? outerRadius : innerRadius
            let pt = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
            if i == 0 {
                path.move(to: pt)
            } else {
                path.addLine(to: pt)
            }
        }
        path.closeSubpath()
        ctx.setFillColor(red: fill.0, green: fill.1, blue: fill.2, alpha: fill.3)
        ctx.addPath(path)
        ctx.fillPath()
        ctx.setStrokeColor(red: stroke.0, green: stroke.1, blue: stroke.2, alpha: stroke.3)
        ctx.setLineWidth(0.95)
        ctx.addPath(path)
        ctx.strokePath()
    }

    private static func drawMiniSnowflakeGlyph(
        in ctx: CGContext,
        center: CGPoint,
        radius: CGFloat,
        color: (CGFloat, CGFloat, CGFloat, CGFloat),
        lineWidth: CGFloat
    ) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.setStrokeColor(red: color.0, green: color.1, blue: color.2, alpha: color.3)
        ctx.setLineWidth(lineWidth)
        ctx.setLineCap(.round)
        for arm in 0..<3 {
            let a = CGFloat(arm) * (.pi / 3.0)
            let dx = cos(a) * radius
            let dy = sin(a) * radius
            ctx.move(to: CGPoint(x: -dx, y: -dy))
            ctx.addLine(to: CGPoint(x: dx, y: dy))
        }
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawHollySprig(in ctx: CGContext, center: CGPoint, scale: CGFloat) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.scaleBy(x: scale, y: scale)

        // Two glossy emerald holly leaves
        for sign: CGFloat in [-1, 1] {
            let leaf = CGMutablePath()
            leaf.move(to: .zero)
            leaf.addQuadCurve(to: CGPoint(x: sign * 8.5, y: -2.2), control: CGPoint(x: sign * 4.5, y: -5.4))
            leaf.addQuadCurve(to: .zero, control: CGPoint(x: sign * 5.0, y: 3.4))
            leaf.closeSubpath()
            ctx.setFillColor(red: 0.12, green: 0.52, blue: 0.26, alpha: 0.98)
            ctx.addPath(leaf)
            ctx.fillPath()
            ctx.setStrokeColor(red: 0.06, green: 0.30, blue: 0.14, alpha: 0.85)
            ctx.setLineWidth(0.75)
            ctx.addPath(leaf)
            ctx.strokePath()
        }

        // Three bright ruby berries
        let berries: [(CGFloat, CGFloat)] = [(-1.8, 0.8), (1.8, 0.8), (0.0, -1.6)]
        for (bx, by) in berries {
            ctx.setFillColor(red: 0.92, green: 0.14, blue: 0.22, alpha: 1.0)
            ctx.fillEllipse(in: CGRect(x: bx - 1.7, y: by - 1.7, width: 3.4, height: 3.4))
            ctx.setFillColor(red: 1.0, green: 0.86, blue: 0.86, alpha: 0.85)
            ctx.fillEllipse(in: CGRect(x: bx - 0.8, y: by - 1.0, width: 0.9, height: 0.9))
        }

        ctx.restoreGState()
    }

    private static func drawMiniHeart(in ctx: CGContext, center: CGPoint, size: CGFloat, alpha: CGFloat) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: size * 0.9))
        path.addCurve(
            to: CGPoint(x: -size, y: -size * 0.25),
            control1: CGPoint(x: -size * 0.65, y: size * 0.55),
            control2: CGPoint(x: -size, y: size * 0.15)
        )
        path.addArc(center: CGPoint(x: -size * 0.5, y: -size * 0.25), radius: size * 0.5, startAngle: .pi, endAngle: 0, clockwise: false)
        path.addArc(center: CGPoint(x: size * 0.5, y: -size * 0.25), radius: size * 0.5, startAngle: .pi, endAngle: 0, clockwise: false)
        path.addCurve(
            to: CGPoint(x: 0, y: size * 0.9),
            control1: CGPoint(x: size, y: size * 0.15),
            control2: CGPoint(x: size * 0.65, y: size * 0.55)
        )
        path.closeSubpath()
        ctx.setFillColor(red: 0.98, green: 0.34, blue: 0.46, alpha: alpha)
        ctx.addPath(path)
        ctx.fillPath()
        ctx.restoreGState()
    }
}
