import Foundation
import AVFoundation
import QuartzCore
import os

/// Mechanical switch sound profile persisted in `CatSettings` (`"kkPaw.KeySoundProfile"`).
enum KeySoundProfile: String, CaseIterable {
    case off = "off"
    case linear = "linear"
    case tactile = "tactile"
    case clicky = "clicky"
    case mahjong = "mahjong"
    case sleighBell = "sleighBell"

    fileprivate var seedOrdinal: UInt32 {
        switch self {
        case .off:        return 0
        case .linear:     return 1
        case .tactile:    return 2
        case .clicky:     return 3
        case .mahjong:    return 4
        case .sleighBell: return 5
        }
    }
}

/// Festive holiday audio chime kinds played via `KeySoundEngine.shared.playHolidayChime(_:)`.
enum HolidayChimeKind: Hashable {
    case giftUnwrap
    case treeStar
    case bellTap
}

/// Keycap acoustic geometry class for stabilizer & cavity tuning.
enum KeyStabilizerClass: Int, CaseIterable {
    case standard = 0    // 1u - 1.5u regular keys
    case stabilized = 1  // Enter, Shift, Backspace, CapsLock
    case spacebar = 2    // 6.25u Spacebar

    static func forKey(_ key: PhysicalKey) -> KeyStabilizerClass {
        switch key {
        case .space:
            return .spacebar
        case .enter, .backspace, .forwardDelete, .leftShift, .rightShift, .capsLock:
            return .stabilized
        default:
            return .standard
        }
    }
}

private struct KeySoundRng {
    var state: UInt32

    init(_ seed: UInt32) {
        state = seed &* 2_654_435_761 &+ 1
    }

    mutating func uniform() -> Float {
        state = state &* 1_664_525 &+ 1_013_904_223
        return Float((state >> 8) & 0xFF_FFFF) / Float(0xFF_FFFF)
    }

    mutating func bipolar() -> Float {
        uniform() * 2.0 - 1.0
    }
}

/// Damped modal cavity resonance oscillator with smooth attack:
/// `y(t) = amp * (1 - exp(-t / attack)) * exp(-t / tau) * sin(2 * pi * freq * t)`
private struct KeySoundMode {
    let at: Float
    let freq: Float
    let amp: Float
    let tau: Float
    let attack: Float

    init(_ at: Float, _ freq: Float, _ amp: Float, _ tau: Float, _ attack: Float) {
        self.at = at
        self.freq = freq
        self.amp = amp
        self.tau = tau
        self.attack = attack
    }
}

/// Short band-limited impact micro-transient (0.3–0.8 ms, zero broadband tail hiss).
private struct KeySoundImpact {
    let at: Float
    let amp: Float
    let lowHz: Float
    let highHz: Float
    let tau: Float

    init(_ at: Float, _ amp: Float, _ lowHz: Float, _ highHz: Float, _ tau: Float) {
        self.at = at
        self.amp = amp
        self.lowHz = lowHz
        self.highHz = highHz
        self.tau = tau
    }
}

/// Zero-asset procedural mechanical switch & purr DSP synthesis (48 kHz mono).
enum KeySoundSynth {
    static let sampleRate = 48_000

    private static func addMode(_ out: inout [Float], _ m: KeySoundMode) {
        guard m.amp > 0, m.freq > 0, m.tau > 0 else { return }
        let sr = Float(sampleRate)
        let start = Int(m.at * sr)
        guard start >= 0, start < out.count else { return }
        let invTau = 1.0 / m.tau
        let invAtk: Float = m.attack > 1e-6 ? (1.0 / m.attack) : 0
        let omega = 2.0 * Float.pi * m.freq
        for i in start..<out.count {
            let t = Float(i - start) / sr
            let decay = exp(-t * invTau)
            if decay < 1e-4 { break }
            let atk: Float = invAtk > 0 ? (1.0 - exp(-t * invAtk)) : 1.0
            out[i] += m.amp * atk * decay * sin(omega * t)
        }
    }

    private static func addImpact(_ out: inout [Float], _ imp: KeySoundImpact, _ rng: inout KeySoundRng) {
        guard imp.amp > 0, imp.tau > 0 else { return }
        let sr = Float(sampleRate)
        let start = Int(imp.at * sr)
        guard start >= 0, start < out.count else { return }
        let aLow = 1.0 - exp(-2.0 * Float.pi * imp.lowHz / sr)
        let aHigh: Float = imp.highHz > 0 ? (1.0 - exp(-2.0 * Float.pi * imp.highHz / sr)) : 0
        let invTau = 1.0 / imp.tau
        var lp: Float = 0
        var hpState: Float = 0
        for i in start..<out.count {
            let t = Float(i - start) / sr
            let env = exp(-t * invTau)
            if env < 1e-4 { break }
            lp += aLow * (rng.bipolar() - lp)
            var x = lp
            if aHigh > 0 {
                hpState += aHigh * (x - hpState)
                x -= hpState
            }
            out[i] += imp.amp * env * x
        }
    }

    /// Convenience wrapper matching two-bucket `wide` signature.
    static func synthesize(_ profile: KeySoundProfile, down: Bool, wide: Bool, seed: UInt32 = 1) -> [Float] {
        synthesize(profile, down: down, stabilizer: wide ? .stabilized : .standard, seed: seed)
    }

    /// Synthesizes one press (`down = true`) or release (`down = false`) sample buffer using
    /// damped modal cavity synthesis and ceiling-only gain.
    static func synthesize(
        _ profile: KeySoundProfile,
        down: Bool,
        stabilizer: KeyStabilizerClass,
        seed: UInt32 = 1
    ) -> [Float] {
        guard profile != .off else { return [] }

        let stabBits = UInt32(stabilizer.rawValue)
        let rngSeed = seed &* 6 &+ (down ? 0 : 1) &+ stabBits &* 2 &+ profile.seedOrdinal &* 977
        var rng = KeySoundRng(rngSeed)

        let pitchJitter: Float = (profile == .mahjong || profile == .sleighBell) ? 0.020 : 0.035
        let pitchMultiplier: Float
        let levelMultiplier: Float
        let duration: Float

        switch stabilizer {
        case .standard:
            pitchMultiplier = 1.0
            levelMultiplier = 1.0
            duration = (profile == .sleighBell) ? (down ? 0.115 : 0.072) : (down ? 0.075 : 0.055)
        case .stabilized:
            pitchMultiplier = 0.88
            levelMultiplier = 0.95
            duration = (profile == .sleighBell) ? (down ? 0.125 : 0.078) : (down ? 0.085 : 0.065)
        case .spacebar:
            pitchMultiplier = 0.82
            levelMultiplier = 0.98
            duration = (profile == .sleighBell) ? (down ? 0.135 : 0.082) : (down ? 0.092 : 0.068)
        }

        let pitch = (1.0 + pitchJitter * rng.bipolar()) * pitchMultiplier
        let level = (1.0 + 0.06 * rng.bipolar()) * levelMultiplier
        var out = [Float](repeating: 0, count: Int(duration * Float(sampleRate)))

        let relAmp: Float = down ? 1.0 : 0.45
        let relFreq: Float = down ? 1.0 : 1.08
        let relTau: Float = down ? 1.0 : 0.55
        let fScale = pitch * relFreq

        var modes: [KeySoundMode] = []
        var impacts: [KeySoundImpact] = []

        switch profile {
        case .linear:
            // Red Switch (红轴): muted, warm low-mid POM/nylon bottom-out thud
            modes.append(KeySoundMode(0.000, 190 * fScale, 0.30 * relAmp, 0.018 * relTau, 0.00030))
            modes.append(KeySoundMode(0.000, 420 * fScale, 0.10 * relAmp, 0.009 * relTau, 0.00030))
            modes.append(KeySoundMode(0.000, 900 * fScale, 0.025 * relAmp, 0.003 * relTau, 0.00030))
            impacts.append(KeySoundImpact(0.000, 0.015 * relAmp, 1200 * pitch, 0, 0.0008 * relTau))

        case .tactile:
            // Brown Switch (茶轴): distinct woody mid-frequency tactile bump, then clean bottom-out
            if down {
                modes.append(KeySoundMode(0.000, 720 * fScale, 0.18, 0.005, 0.00015))
                modes.append(KeySoundMode(0.000, 1250 * fScale, 0.07, 0.003, 0.00015))
                impacts.append(KeySoundImpact(0.000, 0.020, 2600 * pitch, 500, 0.0006))
                modes.append(KeySoundMode(0.006, 310 * fScale, 0.24, 0.012, 0.00020))
                modes.append(KeySoundMode(0.006, 950 * fScale, 0.09, 0.006, 0.00020))
                impacts.append(KeySoundImpact(0.006, 0.012, 1800 * pitch, 200, 0.0005))
            } else {
                modes.append(KeySoundMode(0.000, 310 * fScale, 0.24 * relAmp, 0.012 * relTau, 0.00020))
                modes.append(KeySoundMode(0.000, 780 * fScale, 0.12 * relAmp, 0.005 * relTau, 0.00018))
                impacts.append(KeySoundImpact(0.000, 0.009, 2200 * pitch, 400, 0.0005))
            }

        case .clicky:
            // Blue Switch (青轴): crisp metallic click-jacket modes without harsh broadband hiss
            if down {
                modes.append(KeySoundMode(0.000, 2900 * fScale, 0.22, 0.0020, 0.00008))
                modes.append(KeySoundMode(0.000, 4700 * fScale, 0.11, 0.0012, 0.00008))
                impacts.append(KeySoundImpact(0.000, 0.028, 6500 * pitch, 1800, 0.0004))
                modes.append(KeySoundMode(0.008, 260 * fScale, 0.24, 0.010, 0.00018))
                modes.append(KeySoundMode(0.008, 760 * fScale, 0.08, 0.004, 0.00018))
                impacts.append(KeySoundImpact(0.008, 0.014, 2200 * pitch, 0, 0.0005))
            } else {
                modes.append(KeySoundMode(0.000, 2900 * fScale, 0.22 * relAmp, 0.0020 * relTau, 0.00008))
                modes.append(KeySoundMode(0.000, 4700 * fScale, 0.11 * relAmp, 0.0012 * relTau, 0.00008))
                modes.append(KeySoundMode(0.004, 260 * fScale, 0.18 * relAmp, 0.010 * relTau, 0.00018))
                impacts.append(KeySoundImpact(0.000, 0.012, 5800 * pitch, 1800, 0.00035))
            }

        case .mahjong:
            // Mahjong (麻将音): hollow resonant PBT/POM marbly tile clack, near-zero broadband noise
            let cavityShift = 1.0 + 0.04 * rng.bipolar()
            let mainHz = max(650, min(950, 780 * cavityShift)) * fScale
            let warmHz = max(280, min(360, 320 * cavityShift)) * fScale
            modes.append(KeySoundMode(0.000, mainHz, 0.28 * relAmp, 0.012 * relTau, 0.00015))
            modes.append(KeySoundMode(0.000, warmHz, 0.18 * relAmp, 0.018 * relTau, 0.00015))
            modes.append(KeySoundMode(0.000, 1450 * fScale, 0.055 * relAmp, 0.004 * relTau, 0.00015))
            impacts.append(KeySoundImpact(0.000, 0.0025 * relAmp, 2400 * pitch, 400, 0.0003))

        case .sleighBell:
            // Sleigh Bell (圣诞铃音): delicate celesta + jingle shimmer with pentatonic variation
            let pentatonic: [Float] = [1.0, 1.12246, 1.25992, 1.49831, 1.68179, 1.33484]
            let stepRatio = pentatonic[Int(seed % UInt32(pentatonic.count))]
            let baseHz = 880.0 * stepRatio * fScale
            modes.append(KeySoundMode(0.000, baseHz * 1.00, 0.22 * relAmp, 0.036 * relTau, 0.00028))
            modes.append(KeySoundMode(0.000, baseHz * 2.01, 0.095 * relAmp, 0.022 * relTau, 0.00024))
            modes.append(KeySoundMode(0.000, baseHz * 3.96, 0.036 * relAmp, 0.011 * relTau, 0.00020))
            // Subtle crystalline sleigh-bell shimmer (E7 / G7 partials)
            let shimmerScale = 1.0 + 0.018 * rng.bipolar()
            modes.append(KeySoundMode(0.0012, 2637.0 * shimmerScale, 0.048 * relAmp, 0.016 * relTau, 0.00022))
            modes.append(KeySoundMode(0.0024, 3136.0 * shimmerScale, 0.034 * relAmp, 0.012 * relTau, 0.00022))
            // Gentle soft keybed warmth underneath so typing still feels grounded
            modes.append(KeySoundMode(0.000, 245.0 * fScale, 0.085 * relAmp, 0.011 * relTau, 0.00030))
            impacts.append(KeySoundImpact(0.000, 0.006 * relAmp, 3200 * pitch, 900, 0.00045 * relTau))

        case .off:
            break
        }

        // Stabilizer bar & long-keycap cavity body modes (Enter / Shift / Backspace / Spacebar)
        switch stabilizer {
        case .standard:
            break
        case .stabilized:
            let stabOffset: Float = (down && (profile == .tactile || profile == .clicky)) ? 0.006 : 0.000
            modes.append(KeySoundMode(stabOffset, 165 * fScale, 0.055 * relAmp, 0.015 * relTau, 0.00025))
        case .spacebar:
            let stabOffset: Float = (down && (profile == .tactile || profile == .clicky)) ? 0.006 : 0.000
            modes.append(KeySoundMode(stabOffset, 142 * fScale, 0.085 * relAmp, 0.019 * relTau, 0.00028))
            modes.append(KeySoundMode(stabOffset, 510 * fScale, 0.040 * relAmp, 0.008 * relTau, 0.00020))
        }

        for m in modes { addMode(&out, m) }
        for imp in impacts { addImpact(&out, imp, &rng) }

        var rawPeak: Float = 1e-6
        for s in out { rawPeak = max(rawPeak, abs(s)) }
        let baseGain: Float = 0.95 * level
        let ceiling: Float
        if profile == .sleighBell {
            ceiling = down ? 0.27 : 0.12
        } else {
            ceiling = down ? 0.36 : 0.18
        }
        let gain = baseGain * min(1.0, ceiling / max(1e-6, baseGain * rawPeak))

        // Short ~4 ms end fade-out so clips never terminate on a non-zero sample click.
        let fade = min(out.count, sampleRate / 250)
        if fade > 0 {
            for i in 0..<out.count {
                var g = gain
                let remaining = out.count - i
                if remaining < fade {
                    g *= Float(remaining) / Float(fade)
                }
                out[i] *= g
            }
        }
        return out
    }

    /// Synthesizes a pre-baked 48 kHz mono celesta + sleigh-bell holiday chime.
    static func synthesizeHolidayChime(_ kind: HolidayChimeKind) -> [Float] {
        let duration: Float
        let notes: [(at: Float, freq: Float, amp: Float, tau: Float)]
        let shimmers: [(at: Float, freq: Float, amp: Float, tau: Float)]

        switch kind {
        case .giftUnwrap:
            duration = 0.56
            notes = [
                (0.000, 1046.50, 0.22, 0.130), // C6
                (0.070, 1318.51, 0.23, 0.135), // E6
                (0.140, 1567.98, 0.24, 0.145), // G6
                (0.215, 2093.00, 0.26, 0.175)  // C7
            ]
            shimmers = [
                (0.010, 2637.0, 0.040, 0.065),
                (0.150, 3136.0, 0.048, 0.075),
                (0.230, 3520.0, 0.036, 0.085)
            ]
        case .treeStar:
            duration = 0.72
            notes = [
                (0.000,  783.99, 0.18, 0.140), // G5
                (0.075, 1046.50, 0.20, 0.150), // C6
                (0.150, 1318.51, 0.22, 0.160), // E6
                (0.225, 1567.98, 0.24, 0.175), // G6
                (0.310, 2093.00, 0.26, 0.220)  // C7
            ]
            shimmers = [
                (0.085, 2637.0, 0.042, 0.070),
                (0.235, 3136.0, 0.052, 0.085),
                (0.325, 4186.0, 0.036, 0.110)
            ]
        case .bellTap:
            duration = 0.26
            notes = [
                (0.000, 1318.51, 0.20, 0.080), // E6
                (0.028, 1567.98, 0.14, 0.075)  // G6
            ]
            shimmers = [
                (0.004, 2637.0, 0.050, 0.045),
                (0.016, 3136.0, 0.042, 0.042)
            ]
        }

        var out = [Float](repeating: 0, count: Int(duration * Float(sampleRate)))
        for n in notes {
            addMode(&out, KeySoundMode(n.at, n.freq * 1.00, n.amp, n.tau, 0.0012))
            addMode(&out, KeySoundMode(n.at, n.freq * 2.01, n.amp * 0.36, n.tau * 0.62, 0.0010))
            addMode(&out, KeySoundMode(n.at, n.freq * 3.96, n.amp * 0.12, n.tau * 0.34, 0.0008))
        }
        for s in shimmers {
            addMode(&out, KeySoundMode(s.at, s.freq, s.amp, s.tau, 0.0008))
        }

        var rawPeak: Float = 1e-6
        for sample in out { rawPeak = max(rawPeak, abs(sample)) }
        let ceiling: Float = 0.28
        let gain = min(1.0, ceiling / rawPeak)
        let fade = min(out.count, sampleRate / 80) // ~12.5 ms smooth tail fade
        for i in 0..<out.count {
            var g = gain
            let remaining = out.count - i
            if remaining < fade {
                g *= Float(remaining) / Float(fade)
            }
            out[i] *= g
        }
        return out
    }

    /// Perceptual quadratic gain curve for `volume` in `0...1`.
    static func perceptualGain(_ volume: Float) -> Float {
        let v = max(0, min(1, volume))
        return v * v
    }
}

/// Continuous procedural feline purr generator (~25 Hz vocal-fold motor + ~2.45 s breath envelope
/// + band-passed airway white-noise murmur).
private struct PurrSynth {
    private var rng = KeySoundRng(0x5055_5252)
    private var target: Float = 0
    private var gain: Float = 0.52
    private var env: Float = 0
    private var breathPhase: Float = 0.08
    private var purrPhase: Float = 0
    private var lfoPhase: Float = 0
    private var lp1: Float = 0
    private var lp2: Float = 0
    private var hp: Float = 0

    mutating func setState(enabled: Bool, intensity: Float, volumeGain: Float = 0.52) {
        let clamped = max(0, min(1, intensity))
        target = (enabled && clamped > 0.005) ? clamped : 0
        gain = max(0, volumeGain)
    }

    mutating func resetImmediately() {
        target = 0
        env = 0
        lp1 = 0
        lp2 = 0
        hp = 0
    }

    var wantsOutput: Bool {
        target * gain > 1e-5
    }

    var isActive: Bool {
        wantsOutput || env > 1e-4
    }

    mutating func renderAdd(into out: UnsafeMutablePointer<Float>, frames: Int) -> Bool {
        guard isActive else { return false }

        let pi = Float.pi
        let twoPi = Float.pi * 2.0
        let sr = Float(KeySoundSynth.sampleRate)
        let attack = 1.0 / (0.28 * sr)
        let release = 1.0 / (0.22 * sr)
        let breathInc = 1.0 / (2.45 * sr)
        let alphaHp: Float = 1.0 - 0.9950
        let alphaLpExhale: Float = 0.030
        let alphaLpInhale: Float = 0.048

        var wrote = false
        for i in 0..<frames {
            let desired = target * gain
            if desired > env {
                env = min(desired, env + attack)
            } else {
                env = max(desired, env - release)
            }

            if env <= 1e-5 { continue }

            breathPhase += breathInc
            if breathPhase >= 1.0 { breathPhase -= 1.0 }

            var breathEnv: Float = 0.14
            var purrHz: Float = 25.5
            var lpAlpha = alphaLpInhale
            var noiseWeight: Float = 0.72

            if breathPhase < 0.46 {
                let u = breathPhase / 0.46
                let s = sin(pi * u)
                breathEnv = 0.16 + 0.74 * pow(s, 0.85)
                purrHz = 26.2 + 0.8 * sin(twoPi * u)
                lpAlpha = alphaLpInhale
                noiseWeight = 0.76
            } else if breathPhase < 0.52 {
                breathEnv = 0.16
                purrHz = 24.5
            } else if breathPhase < 0.95 {
                let u = (breathPhase - 0.52) / 0.43
                let s = sin(pi * u)
                breathEnv = 0.18 + 0.82 * pow(s, 0.75)
                purrHz = 23.6 - 0.6 * u
                lpAlpha = alphaLpExhale
                noiseWeight = 0.64
            }

            lfoPhase += 0.37 / sr
            if lfoPhase >= 1.0 { lfoPhase -= 1.0 }
            purrHz += 0.45 * sin(twoPi * lfoPhase)

            purrPhase += purrHz / sr
            if purrPhase >= 1.0 { purrPhase -= 1.0 }

            let th = twoPi * purrPhase
            let harmonic = 0.48 * sin(th) + 0.32 * sin(2.0 * th + 0.2) + 0.14 * sin(3.0 * th + 0.4)
            let pulseMod = 0.45 + 0.55 * (0.5 + 0.5 * sin(th))

            let white = rng.bipolar()
            lp1 += lpAlpha * (white - lp1)
            lp2 += lpAlpha * (lp1 - lp2)
            hp += alphaHp * (lp2 - hp)
            let airwayNoise = (lp2 - hp) * 3.8

            out[i] += (harmonic * 0.14 + airwayNoise * noiseWeight * pulseMod * 0.18) * breathEnv * env
            wrote = true
        }
        return wrote
    }
}

/// Real-time polyphonic switch click & feline purr synthesizer backed by `AVAudioEngine`.
/// Automatically pauses/stops `AVAudioEngine` after silence so idle CPU stays `0.0%`.
final class KeySoundEngine {
    static let shared = KeySoundEngine()

    private static let variants = 6
    private static let maxVoices = 24
    private static let idleStopDelay: TimeInterval = 2.0

    private struct Voice {
        let samples: [Float]
        var pos: Int
        let gain: Float
    }

    /// Lock protecting `voices`, `purr`, `heldKeys`, `heldKeyTimes`, `clipBank`, and `counter`.
    private let lock: UnsafeMutablePointer<os_unfair_lock> = {
        let p = UnsafeMutablePointer<os_unfair_lock>.allocate(capacity: 1)
        p.initialize(to: os_unfair_lock())
        return p
    }()

    private var voices: [Voice] = []
    private var purr = PurrSynth()
    private var heldKeys = Set<PhysicalKey>()
    private var heldKeyTimes: [PhysicalKey: CFTimeInterval] = [:]
    private var lastKeyDownProfile: KeySoundProfile = .off
    private var clipBank: [KeySoundProfile: [[Float]]] = [:]
    private var holidayChimeBank: [HolidayChimeKind: [Float]] = [:]
    private var counter: UInt32 = 1

    private var engine: AVAudioEngine?
    private var configChangeObserver: NSObjectProtocol?
    private var stopWork: DispatchWorkItem?
    private var lastPurrWanted = false

    var isEngineRunning: Bool {
        engine?.isRunning == true
    }

    private init() {}

    deinit {
        if let obs = configChangeObserver {
            NotificationCenter.default.removeObserver(obs)
        }
        engine?.stop()
        lock.deinitialize(count: 1)
        lock.deallocate()
    }

    func playKeyDown(_ key: PhysicalKey, profile: KeySoundProfile, volume: Float = 0.72) {
        let execute: () -> Void = { [weak self] in
            self?.performPlayKey(key, down: true, profile: profile, volume: volume)
        }
        if Thread.isMainThread {
            execute()
        } else {
            DispatchQueue.main.async(execute: execute)
        }
    }

    func playKeyUp(_ key: PhysicalKey, profile: KeySoundProfile, volume: Float = 0.72) {
        let execute: () -> Void = { [weak self] in
            self?.performPlayKey(key, down: false, profile: profile, volume: volume)
        }
        if Thread.isMainThread {
            execute()
        } else {
            DispatchQueue.main.async(execute: execute)
        }
    }

    /// Plays a pre-synthesized celesta + sleigh-bell festive chime ONLY when user audio
    /// (typing switch sound or cat purr sound) is enabled. Reuses the 2s auto-idle stop.
    func playHolidayChime(_ kind: HolidayChimeKind, volume: Float = 0.72) {
        let execute: () -> Void = { [weak self] in
            self?.performPlayHolidayChime(kind, volume: volume)
        }
        if Thread.isMainThread {
            execute()
        } else {
            DispatchQueue.main.async(execute: execute)
        }
    }

    /// Clears the held-key set silently on focus/sleep/visibility change so keys never get stuck
    /// or play orphan release sounds later.
    func resetAllKeys() {
        os_unfair_lock_lock(lock)
        heldKeys.removeAll()
        heldKeyTimes.removeAll()
        os_unfair_lock_unlock(lock)
    }

    /// Updates continuous ~25 Hz feline purr (`intensity` in `0...1`).
    /// When `(!enabled || intensity <= 0.005)` and no switch clips are playing, automatically stops
    /// `AVAudioEngine` after a couple seconds of silence so idle CPU returns to `0.0%`.
    func updatePurr(enabled: Bool, intensity: Float) {
        let execute: () -> Void = { [weak self] in
            self?.performUpdatePurr(enabled: enabled, intensity: intensity)
        }
        if Thread.isMainThread {
            execute()
        } else {
            DispatchQueue.main.async(execute: execute)
        }
    }

    /// Immediately silences all voices + purr and stops `AVAudioEngine`.
    func stopAll() {
        let execute = { [weak self] in
            guard let self else { return }
            self.stopWork?.cancel()
            self.stopWork = nil
            self.lastPurrWanted = false
            os_unfair_lock_lock(self.lock)
            self.heldKeys.removeAll()
            self.heldKeyTimes.removeAll()
            self.voices.removeAll()
            self.purr.resetImmediately()
            os_unfair_lock_unlock(self.lock)
            self.engine?.stop()
        }
        if Thread.isMainThread {
            execute()
        } else {
            DispatchQueue.main.async(execute: execute)
        }
    }

    // MARK: - Main-Thread Engine Control

    private func performPlayKey(_ key: PhysicalKey, down: Bool, profile: KeySoundProfile, volume: Float) {
        let linearGain = KeySoundSynth.perceptualGain(volume)

        if profile == .off || linearGain <= 1e-5 {
            os_unfair_lock_lock(lock)
            heldKeys.remove(key)
            heldKeyTimes.removeValue(forKey: key)
            let idle = voices.isEmpty && !purr.isActive
            os_unfair_lock_unlock(lock)
            if idle && engine?.isRunning == true && stopWork == nil {
                scheduleIdleStop()
            }
            return
        }

        let now = CACurrentMediaTime()
        let clips = clipsForProfile(profile)
        guard !clips.isEmpty else { return }

        let stab = KeyStabilizerClass.forKey(key)
        let bucket = stab.rawValue * 2 + (down ? 0 : 1)

        os_unfair_lock_lock(lock)
        if down {
            // Suppress accidental duplicate keyDown while physically held, without ever allowing permanent stuck mute.
            if heldKeys.contains(key),
               lastKeyDownProfile == profile,
               let prevTime = heldKeyTimes[key],
               now - prevTime < 0.35 {
                os_unfair_lock_unlock(lock)
                return
            }
            heldKeys.insert(key)
            heldKeyTimes[key] = now
            lastKeyDownProfile = profile
        } else {
            let wasHeld = heldKeys.remove(key) != nil
            heldKeyTimes.removeValue(forKey: key)
            if !wasHeld {
                os_unfair_lock_unlock(lock)
                return
            }
        }

        counter = counter &* 1_103_515_245 &+ 12_345
        let variantIdx = Int((counter >> 16) % UInt32(Self.variants))
        let clipIndex = bucket * Self.variants + variantIdx
        let sampleClip = clips[clipIndex]

        if voices.count >= Self.maxVoices {
            voices.removeFirst()
        }
        voices.append(Voice(samples: sampleClip, pos: 0, gain: linearGain))
        os_unfair_lock_unlock(lock)

        stopWork?.cancel()
        stopWork = nil
        startEngineIfNeeded()
        scheduleIdleStop()
    }

    private func performPlayHolidayChime(_ kind: HolidayChimeKind, volume: Float) {
        let settings = CatSettings.shared
        guard settings.keySoundProfile != .off || settings.purrSoundEnabled else { return }
        let linearGain = KeySoundSynth.perceptualGain(volume)
        guard linearGain > 1e-5 else { return }

        let clip: [Float]
        if let cached = holidayChimeBank[kind] {
            clip = cached
        } else {
            let built = KeySoundSynth.synthesizeHolidayChime(kind)
            holidayChimeBank[kind] = built
            clip = built
        }
        guard !clip.isEmpty else { return }

        os_unfair_lock_lock(lock)
        if voices.count >= Self.maxVoices {
            voices.removeFirst()
        }
        voices.append(Voice(samples: clip, pos: 0, gain: linearGain))
        os_unfair_lock_unlock(lock)

        stopWork?.cancel()
        stopWork = nil
        startEngineIfNeeded()
        scheduleIdleStop()
    }

    private func performUpdatePurr(enabled: Bool, intensity: Float) {
        let clamped = max(0, min(1, intensity))
        let wantPurr = enabled && clamped > 0.005

        // Zero-overhead fast path when idle and engine is already stopped.
        if !wantPurr && !lastPurrWanted && engine?.isRunning != true {
            return
        }
        lastPurrWanted = wantPurr

        os_unfair_lock_lock(lock)
        purr.setState(enabled: enabled, intensity: clamped)
        os_unfair_lock_unlock(lock)

        if wantPurr {
            stopWork?.cancel()
            stopWork = nil
            startEngineIfNeeded()
        } else if engine?.isRunning == true && stopWork == nil {
            scheduleIdleStop()
        }
    }

    private func clipsForProfile(_ profile: KeySoundProfile) -> [[Float]] {
        guard profile != .off else { return [] }
        if let existing = clipBank[profile] {
            return existing
        }
        var built: [[Float]] = []
        built.reserveCapacity(KeyStabilizerClass.allCases.count * 2 * Self.variants)
        for stab in KeyStabilizerClass.allCases {
            for down in [true, false] {
                for v in 0..<Self.variants {
                    built.append(
                        KeySoundSynth.synthesize(profile, down: down, stabilizer: stab, seed: UInt32(v + 1))
                    )
                }
            }
        }
        clipBank[profile] = built
        return built
    }

    private func startEngineIfNeeded() {
        if let running = engine, running.isRunning { return }
        let audio = engine ?? makeEngine()
        engine = audio
        do {
            try audio.start()
        } catch {
            // Output device temporarily unavailable; rebuild cleanly on next trigger.
            teardownEngineInstance()
        }
    }

    private func makeEngine() -> AVAudioEngine {
        if let obs = configChangeObserver {
            NotificationCenter.default.removeObserver(obs)
            configChangeObserver = nil
        }

        let newEngine = AVAudioEngine()
        let format = AVAudioFormat(standardFormatWithSampleRate: Double(KeySoundSynth.sampleRate), channels: 1)!
        let source = AVAudioSourceNode(format: format) { [weak self] isSilence, _, frameCount, bufferList -> OSStatus in
            let buffers = UnsafeMutableAudioBufferListPointer(bufferList)
            let frames = Int(frameCount)
            guard let self, let first = buffers.first, let data = first.mData else {
                isSilence.pointee = true
                return noErr
            }
            let out = data.assumingMemoryBound(to: Float.self)
            let sounded = self.renderAudio(into: out, frames: frames)
            for extra in buffers.dropFirst() {
                if let dst = extra.mData {
                    dst.copyMemory(from: data, byteCount: frames * MemoryLayout<Float>.size)
                }
            }
            isSilence.pointee = ObjCBool(!sounded)
            return noErr
        }

        newEngine.attach(source)
        if #available(macOS 27.0, *) {
            try? newEngine.connectNode(source, to: newEngine.mainMixerNode, format: format)
        } else {
            newEngine.connect(source, to: newEngine.mainMixerNode, format: format)
        }
        newEngine.prepare()

        configChangeObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange,
            object: newEngine,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            self.teardownEngineInstance()
            if self.lastPurrWanted {
                self.startEngineIfNeeded()
            }
        }

        return newEngine
    }

    private func teardownEngineInstance() {
        if let obs = configChangeObserver {
            NotificationCenter.default.removeObserver(obs)
            configChangeObserver = nil
        }
        engine?.stop()
        engine = nil
    }

    /// Audio render callback: mixes active switch voices + continuous purr under `os_unfair_lock`.
    private func renderAudio(into out: UnsafeMutablePointer<Float>, frames: Int) -> Bool {
        out.initialize(repeating: 0, count: frames)
        os_unfair_lock_lock(lock)
        defer { os_unfair_lock_unlock(lock) }

        let hadVoices = !voices.isEmpty
        let hasPurr = purr.isActive
        if !hadVoices && !hasPurr {
            return false
        }

        for i in voices.indices {
            let base = voices[i].pos
            let count = max(0, min(frames, voices[i].samples.count - base))
            let gain = voices[i].gain
            let samples = voices[i].samples
            samples.withUnsafeBufferPointer { buf in
                for j in 0..<count {
                    out[j] += buf[base + j] * gain
                }
            }
            voices[i].pos = base + count
        }
        voices.removeAll { $0.pos >= $0.samples.count }

        let purrWrote = hasPurr && purr.renderAdd(into: out, frames: frames)
        if !hadVoices && !purrWrote {
            return false
        }

        // Transparent soft limiter so rapid polyphonic bursts never clip past full scale.
        for j in 0..<frames {
            out[j] = tanh(out[j])
        }
        return true
    }

    private func scheduleIdleStop() {
        stopWork?.cancel()
        var work: DispatchWorkItem!
        work = DispatchWorkItem { [weak self] in
            guard let self, self.stopWork === work else { return }
            self.stopWork = nil
            os_unfair_lock_lock(self.lock)
            let busy = !self.voices.isEmpty || self.purr.isActive
            os_unfair_lock_unlock(self.lock)
            if busy {
                self.scheduleIdleStop()
            } else {
                self.stopIdleEngine()
            }
        }
        stopWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.idleStopDelay, execute: work)
    }

    private func stopIdleEngine() {
        stopWork?.cancel()
        stopWork = nil
        engine?.stop()
        os_unfair_lock_lock(lock)
        voices.removeAll()
        os_unfair_lock_unlock(lock)
    }
}
