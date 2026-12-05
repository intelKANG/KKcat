import Foundation
import CoreGraphics
import AppKit

// MARK: - Themes & Settings

enum KeyboardTheme: String, CaseIterable {
    case classicMilk = "经典奶白暖黄 (原版)"
    case midnightHacker = "暗夜极客黑"
    case retroCream = "复古奶油灰"
    case christmasHolly = "圣诞红绿"
}

enum KeyboardMarqueeMode: String, CaseIterable {
    case sweep = "sweep"
    case loop = "loop"
    case ripple = "ripple"
    case all = "all"
}

enum PointerPadMode: String, CaseIterable {
    case auto = "auto"
    case trackpad = "trackpad"
    case mouse = "mouse"
}

enum CatCoatTheme: String, CaseIterable {
    case silverWuhua = "银渐层-五花"
    case silverShaded = "银渐层-Milkee"
    case tabbyMittens = "狸花猫-抹茶"
    case tabbyNaonao = "狸花猫-闹闹"
    case exoticMimi = "加菲猫-咪咪"
    case classicBlack = "经典小黑猫 (原版)"
    case siamese = "挖煤暹罗猫"
    case shorthair = "美短（银虎斑加白）"
    case orangeWhite = "橘白猫"
    case chinchillaYige = "chinchillaYige"
    case munchkinDobby = "munchkinDobby"
    case goldenDatou = "goldenDatou"
    case ragdollTagore = "ragdollTagore"

    static func saved(_ raw: String) -> Self {
        switch raw {
        case "英短银渐层（胖墩墩）": return .silverShaded
        case "白手套狸花猫（瘦精精）": return .tabbyMittens
        default: return Self(rawValue: raw) ?? .silverShaded
        }
    }

    var defaultEyeTheme: EyeColorTheme {
        switch self {
        case .silverWuhua:    return .wuhuaEmerald
        case .silverShaded:   return .emeraldSilver
        case .tabbyMittens:   return .oliveMeadow
        case .tabbyNaonao:    return .naonaoJadeGreen
        case .exoticMimi:     return .mimiCopperAmber
        case .classicBlack:   return .neonChartreuse
        case .siamese:        return .siameseBlue
        case .shorthair:      return .referenceHazel
        case .orangeWhite:    return .warmAmber
        case .chinchillaYige: return .yigeEmerald
        case .munchkinDobby:  return .dobbySeafoam
        case .goldenDatou:    return .datouLakeGreen
        case .ragdollTagore:  return .tagoreOceanBlue
        }
    }

    var recommendedEyeTheme: EyeColorTheme { defaultEyeTheme }
    var localizedName: String { L10n.buddyName(self) }
}

enum EyeColorTheme: String, CaseIterable {
    case wuhuaEmerald = "五花湖水黑曜圆瞳 (五花标配)"
    case emeraldSilver = "Milkee 雾灰豆青瞳 (Milkee 标配)"
    case oliveMeadow = "抹茶橄榄绿瞳 (抹茶标配)"
    case naonaoJadeGreen = "闹闹清翠绿瞳 (闹闹标配)"
    case mimiCopperAmber = "咪咪琥珀铜瞳 (咪咪标配)"
    case neonChartreuse = "经典荧光黄绿 (原版)"
    case siameseBlue = "暹罗宝石蓝 (暹罗标配)"
    case warmAmber = "琥珀金瞳"
    case iceCyan = "冰晶浅蓝"
    case referenceHazel = "淡金青绿"
    case yigeEmerald = "yigeEmerald"
    case dobbySeafoam = "dobbySeafoam"
    case datouLakeGreen = "datouLakeGreen"
    case tagoreOceanBlue = "tagoreOceanBlue"

    static func saved(_ raw: String, fallback: Self = .emeraldSilver) -> Self {
        switch raw {
        case "淡金青绿（参考图）": return .referenceHazel
        case "英短祖母绿 (银渐层标配)": return .emeraldSilver
        case "狸花橄榄绿 (狸花标配)": return .oliveMeadow
        case "柔和琥珀": return .warmAmber
        default: return Self(rawValue: raw) ?? fallback
        }
    }

    var localizedName: String { L10n.eyeName(self) }

    var primaryColor: NSColor {
        switch self {
        case .wuhuaEmerald:    return NSColor(calibratedRed: 0.36, green: 0.56, blue: 0.48, alpha: 1.0) // 五花深湖水翡翠绿边
        case .emeraldSilver:   return NSColor(calibratedRed: 0.60, green: 0.63, blue: 0.53, alpha: 1.0) // 真实低饱和雾灰豆青色
        case .oliveMeadow:     return NSColor(calibratedRed: 0.70, green: 0.80, blue: 0.39, alpha: 1.0) // 明亮狸花黄绿橄榄瞳
        case .naonaoJadeGreen: return NSColor(calibratedRed: 0.72, green: 0.86, blue: 0.56, alpha: 1.0) // 闹闹清透浅翡绿圆瞳
        case .mimiCopperAmber: return NSColor(calibratedRed: 0.83, green: 0.51, blue: 0.17, alpha: 1.0) // 咪咪浓郁焦糖琥珀铜瞳
        case .neonChartreuse:  return NSColor(calibratedRed: 0.79, green: 0.95, blue: 0.25, alpha: 1.0) // #C9F240
        case .siameseBlue:     return NSColor(calibratedRed: 0.69, green: 0.855, blue: 0.95, alpha: 1.0) // #B0DAF2 通透浅淡冰蓝
        case .warmAmber:       return NSColor(calibratedRed: 0.98, green: 0.76, blue: 0.22, alpha: 1.0)
        case .iceCyan:         return NSColor(calibratedRed: 0.45, green: 0.92, blue: 0.96, alpha: 1.0)
        case .referenceHazel:  return NSColor(calibratedRed: 218.0/255, green: 178.0/255, blue: 87.0/255, alpha: 1)
        case .yigeEmerald:     return NSColor(calibratedRed: 95.0/255, green: 163.0/255, blue: 135.0/255, alpha: 1.0) // #5FA387
        case .dobbySeafoam:    return NSColor(calibratedRed: 111.0/255, green: 161.0/255, blue: 147.0/255, alpha: 1.0) // #6FA193
        case .datouLakeGreen:  return NSColor(calibratedRed: 94.0/255, green: 143.0/255, blue: 128.0/255, alpha: 1.0) // #5E8F80
        case .tagoreOceanBlue: return NSColor(calibratedRed: 53.0/255, green: 114.0/255, blue: 166.0/255, alpha: 1.0) // #3572A6
        }
    }

    var glowColor: NSColor {
        switch self {
        case .wuhuaEmerald:    return NSColor(calibratedRed: 0.42, green: 0.66, blue: 0.56, alpha: 0.85)
        case .emeraldSilver:   return NSColor(calibratedRed: 0.62, green: 0.66, blue: 0.55, alpha: 0.85)
        case .oliveMeadow:     return NSColor(calibratedRed: 0.72, green: 0.84, blue: 0.38, alpha: 0.85)
        case .naonaoJadeGreen: return NSColor(calibratedRed: 0.74, green: 0.88, blue: 0.58, alpha: 0.85)
        case .mimiCopperAmber: return NSColor(calibratedRed: 0.86, green: 0.54, blue: 0.19, alpha: 0.85)
        case .neonChartreuse:  return NSColor(calibratedRed: 0.77, green: 0.95, blue: 0.24, alpha: 0.85)
        case .siameseBlue:     return NSColor(calibratedRed: 0.68, green: 0.85, blue: 0.95, alpha: 0.80)
        case .warmAmber:       return NSColor(calibratedRed: 0.98, green: 0.74, blue: 0.20, alpha: 0.85)
        case .iceCyan:         return NSColor(calibratedRed: 0.42, green: 0.90, blue: 0.98, alpha: 0.85)
        case .referenceHazel:  return NSColor(calibratedRed: 218.0/255, green: 178.0/255, blue: 87.0/255, alpha: 0.85)
        case .yigeEmerald:     return NSColor(calibratedRed: 143.0/255, green: 209.0/255, blue: 181.0/255, alpha: 0.85) // #8FD1B5
        case .dobbySeafoam:    return NSColor(calibratedRed: 158.0/255, green: 200.0/255, blue: 186.0/255, alpha: 0.85) // #9EC8BA
        case .datouLakeGreen:  return NSColor(calibratedRed: 139.0/255, green: 186.0/255, blue: 169.0/255, alpha: 0.85) // #8BBAA9
        case .tagoreOceanBlue: return NSColor(calibratedRed: 99.0/255, green: 164.0/255, blue: 212.0/255, alpha: 0.85) // #63A4D4
        }
    }
}

enum CatHat: String, CaseIterable {
    case none = "none"
    case tangerine = "tangerine"
    case frogBeanie = "frogBeanie"
    case pomBeanie = "pomBeanie"
    case miniCrown = "miniCrown"
    case strawHat = "strawHat"
    case santaHat = "santaHat"
    case reindeerAntlers = "reindeerAntlers"

    static func saved(_ raw: String) -> Self {
        Self(rawValue: raw) ?? .none
    }

    var isChristmasExclusive: Bool {
        self == .santaHat || self == .reindeerAntlers
    }

    var localizedName: String { L10n.hatName(self) }
}

enum CatAccessory: String, CaseIterable {
    case none = "none"
    case luckyRedScarf = "luckyRedScarf"
    case fuScarfCollar = "fuScarfCollar"
    case plaidScarf = "plaidScarf"
    case sageKnitBib = "sageKnitBib"
    case goldBellCollar = "goldBellCollar"
    case pearlFlowerCollar = "pearlFlowerCollar"
    case pinkBowtie = "pinkBowtie"
    case hollyBellCollar = "hollyBellCollar"
    case nordicSweaterBib = "nordicSweaterBib"

    static func saved(_ raw: String) -> Self {
        Self(rawValue: raw) ?? .none
    }

    var isChristmasExclusive: Bool {
        self == .hollyBellCollar || self == .nordicSweaterBib
    }

    var localizedName: String { L10n.accessoryName(self) }
}

enum DuoActivityFrequency: String, CaseIterable {
    case quiet = "quiet"
    case normal = "normal"
    case lively = "lively"
}

enum DuoSpacing: String, CaseIterable {
    case cozy = "cozy"         // 76pt
    case balanced = "balanced" // 96pt (NEW DEFAULT — chubby Milkee never blocks Matcha!)
    case roomy = "roomy"       // 112pt

    var points: CGFloat {
        switch self {
        case .cozy:     return 76.0
        case .balanced: return 96.0
        case .roomy:    return 112.0
        }
    }
}

final class CatSettings {
    static let shared = CatSettings()

    private static let legacyKKcatDomain = UserDefaults.standard.persistentDomain(forName: "com.kang.kkcat")

    private static func readObject(_ d: UserDefaults, _ key: String) -> Any? {
        if let v = d.object(forKey: "kkPaw.\(key)") { return v }
        if let v = d.object(forKey: "KKcat.\(key)") { return v }
        if let v = d.object(forKey: "KuroCat.\(key)") { return v }
        if let legacy = legacyKKcatDomain {
            if let v = legacy["KKcat.\(key)"] { return v }
            if let v = legacy["KuroCat.\(key)"] { return v }
        }
        return nil
    }

    private static func readBool(_ d: UserDefaults, _ key: String, default defaultValue: Bool) -> Bool {
        if let v = readObject(d, key) as? Bool { return v }
        return defaultValue
    }

    private static func readInt(_ d: UserDefaults, _ key: String, default defaultValue: Int) -> Int {
        if let v = readObject(d, key) as? Int { return v }
        if let v = readObject(d, key) as? NSNumber { return v.intValue }
        return defaultValue
    }

    private static func readDouble(_ d: UserDefaults, _ key: String) -> Double? {
        if let v = readObject(d, key) as? Double { return v }
        if let v = readObject(d, key) as? NSNumber { return v.doubleValue }
        return nil
    }

    private static func readString(_ d: UserDefaults, _ key: String) -> String? {
        readObject(d, key) as? String
    }

    var showKeyBadges: Bool {
        didSet { UserDefaults.standard.set(showKeyBadges, forKey: "kkPaw.ShowKeyBadges") }
    }
    var showKeyLegends: Bool {
        didSet { UserDefaults.standard.set(showKeyLegends, forKey: "kkPaw.ShowKeyLegends") }
    }
    let footEasterEgg: Bool = true
    let tailEasterEgg: Bool = true
    let petInteraction: Bool = true
    var keyboardMarquee: Bool {
        didSet { UserDefaults.standard.set(keyboardMarquee, forKey: "kkPaw.KeyboardMarquee") }
    }
    var marqueeMode: KeyboardMarqueeMode {
        didSet { UserDefaults.standard.set(marqueeMode.rawValue, forKey: "kkPaw.MarqueeMode") }
    }
    var musicHeadphones: Bool {
        didSet { UserDefaults.standard.set(musicHeadphones, forKey: "kkPaw.MusicHeadphones") }
    }
    var pointerPadMode: PointerPadMode {
        didSet { UserDefaults.standard.set(pointerPadMode.rawValue, forKey: "kkPaw.PointerPadMode") }
    }
    var effectiveUsesTrackpad: Bool {
        switch pointerPadMode {
        case .auto:     return InputEngine.shared.prefersTrackpadAuto
        case .trackpad: return true
        case .mouse:    return false
        }
    }
    var keySoundProfile: KeySoundProfile {
        didSet { UserDefaults.standard.set(keySoundProfile.rawValue, forKey: "kkPaw.KeySoundProfile") }
    }
    var purrSoundEnabled: Bool {
        didSet {
            UserDefaults.standard.set(purrSoundEnabled, forKey: "kkPaw.PurrSoundEnabled")
            UserDefaults.standard.set(purrSoundEnabled, forKey: "kkPaw.PurrSound")
        }
    }
    var highFrameRate: Bool {
        didSet { UserDefaults.standard.set(highFrameRate, forKey: "kkPaw.HighFPS") }
    }
    /// Fixed 0 (desktop overlay); kept read-only for renderer/test compatibility.
    let obsCaptureMode: Int = 0
    let obsHideDesktop: Bool = false
    /// Automatically hide the companion when another app enters fullscreen on the same screen
    var autoHideFullscreen: Bool {
        didSet { UserDefaults.standard.set(autoHideFullscreen, forKey: "kkPaw.AutoHideFullscreen") }
    }
    var flipHorizontal: Bool {
        didSet { UserDefaults.standard.set(flipHorizontal, forKey: "kkPaw.FlipHorizontal") }
    }
    /// "auto" or an `AppLanguage` rawValue ("en", "zh-Hans", "zh-Hant", "ja", "ko", "es", "fr", "de")
    var language: String {
        didSet { UserDefaults.standard.set(language, forKey: "kkPaw.Language") }
    }
    var isEnglish: Bool { L10n.current == .en }
    /// Runtime-only interactive resize & flip bounding box (toggled via double-click or menu)
    var isEditMode: Bool = false
    var lockPosition: Bool {
        didSet { UserDefaults.standard.set(lockPosition, forKey: "kkPaw.LockPosition") }
    }
    var windowOpacity: Double {
        didSet {
            let clamped = min(1.0, max(0.3, windowOpacity))
            if windowOpacity != clamped {
                windowOpacity = clamped
            }
            UserDefaults.standard.set(windowOpacity, forKey: "kkPaw.WindowOpacity")
        }
    }
    var fullClickThrough: Bool {
        didSet { UserDefaults.standard.set(fullClickThrough, forKey: "kkPaw.FullClickThrough") }
    }
    var fullScreenOverlay: Bool {
        didSet { UserDefaults.standard.set(fullScreenOverlay, forKey: "kkPaw.FullScreenOverlay") }
    }
    var scale: CGFloat {
        didSet { UserDefaults.standard.set(Double(scale), forKey: "kkPaw.Scale") }
    }
    var coatTheme: CatCoatTheme {
        didSet { UserDefaults.standard.set(coatTheme.rawValue, forKey: "kkPaw.CoatTheme") }
    }
    var keyboardTheme: KeyboardTheme {
        didSet { UserDefaults.standard.set(keyboardTheme.rawValue, forKey: "kkPaw.KeyboardTheme") }
    }
    var eyeTheme: EyeColorTheme {
        didSet { UserDefaults.standard.set(eyeTheme.rawValue, forKey: "kkPaw.EyeTheme") }
    }
    var hat: CatHat {
        didSet { UserDefaults.standard.set(hat.rawValue, forKey: "kkPaw.Hat") }
    }
    var accessory: CatAccessory {
        didSet { UserDefaults.standard.set(accessory.rawValue, forKey: "kkPaw.Accessory") }
    }
    var duoMode: Bool {
        didSet { UserDefaults.standard.set(duoMode, forKey: "kkPaw.DuoMode") }
    }
    var partnerCoatTheme: CatCoatTheme {
        didSet { UserDefaults.standard.set(partnerCoatTheme.rawValue, forKey: "kkPaw.PartnerCoatTheme") }
    }
    var partnerEyeTheme: EyeColorTheme {
        didSet { UserDefaults.standard.set(partnerEyeTheme.rawValue, forKey: "kkPaw.PartnerEyeTheme") }
    }
    var partnerHat: CatHat {
        didSet { UserDefaults.standard.set(partnerHat.rawValue, forKey: "kkPaw.PartnerHat") }
    }
    var partnerAccessory: CatAccessory {
        didSet { UserDefaults.standard.set(partnerAccessory.rawValue, forKey: "kkPaw.PartnerAccessory") }
    }
    var duoFrequency: DuoActivityFrequency {
        didSet { UserDefaults.standard.set(duoFrequency.rawValue, forKey: "kkPaw.DuoFrequency") }
    }
    var duoSpacing: DuoSpacing {
        didSet { UserDefaults.standard.set(duoSpacing.rawValue, forKey: "kkPaw.DuoSpacing") }
    }
    var totalPetCount: Int {
        didSet { UserDefaults.standard.set(totalPetCount, forKey: "kkPaw.PetCount") }
    }
    var autoCheckUpdates: Bool {
        didSet { UserDefaults.standard.set(autoCheckUpdates, forKey: "kkPaw.AutoCheckUpdates") }
    }
    var autoRestartOnUpdate: Bool {
        didSet { UserDefaults.standard.set(autoRestartOnUpdate, forKey: "kkPaw.AutoRestartOnUpdate") }
    }

    // Seasonal Christmas festival preferences (v1.8.0)
    var christmasMode: ChristmasMode {
        didSet { UserDefaults.standard.set(christmasMode.rawValue, forKey: "kkPaw.ChristmasMode") }
    }
    var christmasSnow: Bool {
        didSet { UserDefaults.standard.set(christmasSnow, forKey: "kkPaw.ChristmasSnow") }
    }
    var christmasDeskDecor: Bool {
        didSet { UserDefaults.standard.set(christmasDeskDecor, forKey: "kkPaw.ChristmasDeskDecor") }
    }
    var christmasInteractions: Bool {
        didSet { UserDefaults.standard.set(christmasInteractions, forKey: "kkPaw.ChristmasInteractions") }
    }
    var lastAutoChristmasDressYear: Int {
        didSet { UserDefaults.standard.set(lastAutoChristmasDressYear, forKey: "kkPaw.LastAutoChristmasDressYear") }
    }
    var unlockedGiftPrizes: Set<Int> {
        didSet { UserDefaults.standard.set(Array(unlockedGiftPrizes).sorted(), forKey: "kkPaw.UnlockedChristmasGiftPrizes") }
    }
    var hasShownWelcomeGuide: Bool {
        didSet { UserDefaults.standard.set(hasShownWelcomeGuide, forKey: "kkPaw.HasShownWelcomeGuideV1") }
    }
    private(set) var cachedInChristmasWindow: Bool = false
    private(set) var cachedIsChristmasEveOrDay: Bool = false

    @discardableResult
    func unlockGiftPrize(_ prize: ChristmasGiftPrize) -> Bool {
        unlockedGiftPrizes.insert(prize.rawValue).inserted
    }

    func applyRandomChristmasOutfit() {
        let festiveHats: [CatHat] = [.santaHat, .reindeerAntlers]
        let festiveAccessories: [CatAccessory] = [.hollyBellCollar, .nordicSweaterBib]
        var allPairs: [(CatHat, CatAccessory)] = []
        for h in festiveHats {
            for a in festiveAccessories {
                allPairs.append((h, a))
            }
        }
        let primaryCandidates = allPairs.filter { $0.0 != hat || $0.1 != accessory }
        let pickedPrimary = (primaryCandidates.randomElement() ?? allPairs.randomElement() ?? (.santaHat, .hollyBellCollar))
        hat = pickedPrimary.0
        accessory = pickedPrimary.1

        if duoMode {
            let complementary = allPairs.filter {
                $0.0 != pickedPrimary.0 && $0.1 != pickedPrimary.1 && ($0.0 != partnerHat || $0.1 != partnerAccessory)
            }
            let diffFromPrimary = allPairs.filter { $0.0 != pickedPrimary.0 || $0.1 != pickedPrimary.1 }
            let diffFromPrev = diffFromPrimary.filter { $0.0 != partnerHat || $0.1 != partnerAccessory }
            let pickedPartner = complementary.randomElement()
                ?? diffFromPrev.randomElement()
                ?? diffFromPrimary.randomElement()
                ?? (.reindeerAntlers, .nordicSweaterBib)
            partnerHat = pickedPartner.0
            partnerAccessory = pickedPartner.1
        }
    }

    @discardableResult
    func applyAnnualAutoChristmasOutfitIfNeeded(now: Date = Date()) -> Bool {
        guard HolidayCalendar.isChristmasActive(mode: christmasMode, now: now) else {
            return false
        }
        let currentYear = Calendar.autoupdatingCurrent.component(.year, from: now)
        guard currentYear > lastAutoChristmasDressYear else { return false }
        lastAutoChristmasDressYear = currentYear
        applyRandomChristmasOutfit()
        return true
    }

    var effectiveChristmasActive: Bool {
        switch christmasMode {
        case .on:   return true
        case .off:  return false
        case .auto: return cachedInChristmasWindow
        }
    }

    @discardableResult
    func refreshSeasonalState(now: Date = Date()) -> Bool {
        let inWindow = HolidayCalendar.isWithinChristmasWindow(now)
        let isEveOrDay = HolidayCalendar.isChristmasEveOrDay(now)
        let changed = (inWindow != cachedInChristmasWindow) || (isEveOrDay != cachedIsChristmasEveOrDay)
        cachedInChristmasWindow = inWindow
        cachedIsChristmasEveOrDay = isEveOrDay
        return changed
    }

    func swapDuoBuddies() {
        let oldLeftCoat = coatTheme
        let oldLeftEye = eyeTheme
        let oldLeftHat = hat
        let oldLeftAccessory = accessory
        coatTheme = partnerCoatTheme
        eyeTheme = partnerEyeTheme
        hat = partnerHat
        accessory = partnerAccessory
        partnerCoatTheme = oldLeftCoat
        partnerEyeTheme = oldLeftEye
        partnerHat = oldLeftHat
        partnerAccessory = oldLeftAccessory
    }

    private init() {
        let d = UserDefaults.standard
        showKeyBadges = Self.readBool(d, "ShowKeyBadges", default: true)
        showKeyLegends = Self.readBool(d, "ShowKeyLegends", default: true)
        keyboardMarquee = Self.readBool(d, "KeyboardMarquee", default: false)
        if let rawMarquee = Self.readString(d, "MarqueeMode"),
           let mode = KeyboardMarqueeMode(rawValue: rawMarquee) {
            marqueeMode = mode
        } else {
            marqueeMode = .ripple
        }
        musicHeadphones = Self.readBool(d, "MusicHeadphones", default: true)
        if let rawPointerMode = Self.readString(d, "PointerPadMode"),
           let mode = PointerPadMode(rawValue: rawPointerMode) {
            pointerPadMode = mode
        } else {
            pointerPadMode = .auto
        }
        if let rawSoundProfile = Self.readString(d, "KeySoundProfile"),
           let profile = KeySoundProfile(rawValue: rawSoundProfile) {
            keySoundProfile = profile
        } else {
            keySoundProfile = .off
        }
        if let savedPurr = Self.readObject(d, "PurrSoundEnabled") as? Bool {
            purrSoundEnabled = savedPurr
        } else if let legacyPurr = Self.readObject(d, "PurrSound") as? Bool {
            purrSoundEnabled = legacyPurr
        } else {
            purrSoundEnabled = true
        }
        highFrameRate = Self.readBool(d, "HighFPS", default: true)
        autoHideFullscreen = Self.readBool(d, "AutoHideFullscreen", default: false)
        flipHorizontal = Self.readBool(d, "FlipHorizontal", default: false)
        language = AppLanguage.normalizedPreference(Self.readString(d, "Language") ?? "auto")
        lockPosition = Self.readBool(d, "LockPosition", default: false)
        if let savedOpacity = Self.readDouble(d, "WindowOpacity") {
            windowOpacity = min(1.0, max(0.3, savedOpacity))
        } else {
            windowOpacity = 1.0
        }
        fullClickThrough = Self.readBool(d, "FullClickThrough", default: false)
        fullScreenOverlay = Self.readBool(d, "FullScreenOverlay", default: true)
        let savedScale = Self.readDouble(d, "Scale") ?? 0
        scale = savedScale > 0.3 ? CGFloat(savedScale) : 1.0
        if let rawCoat = Self.readString(d, "CoatTheme"), !rawCoat.isEmpty {
            coatTheme = CatCoatTheme.saved(rawCoat)
        } else {
            coatTheme = .silverShaded
        }
        keyboardTheme = KeyboardTheme(rawValue: Self.readString(d, "KeyboardTheme") ?? "") ?? .classicMilk
        if let savedEye = Self.readString(d, "EyeTheme"), !savedEye.isEmpty {
            eyeTheme = EyeColorTheme.saved(savedEye, fallback: coatTheme.defaultEyeTheme)
        } else {
            eyeTheme = coatTheme.defaultEyeTheme
        }
        hat = CatHat.saved(Self.readString(d, "Hat") ?? "")
        accessory = CatAccessory.saved(Self.readString(d, "Accessory") ?? "")
        duoMode = Self.readBool(d, "DuoMode", default: false)
        if let rawPartnerCoat = Self.readString(d, "PartnerCoatTheme"), !rawPartnerCoat.isEmpty {
            partnerCoatTheme = CatCoatTheme.saved(rawPartnerCoat)
        } else {
            partnerCoatTheme = .tabbyMittens
        }
        if let rawPartnerEye = Self.readString(d, "PartnerEyeTheme"), !rawPartnerEye.isEmpty {
            partnerEyeTheme = EyeColorTheme.saved(rawPartnerEye, fallback: partnerCoatTheme.defaultEyeTheme)
        } else {
            partnerEyeTheme = partnerCoatTheme.defaultEyeTheme
        }
        partnerHat = CatHat.saved(Self.readString(d, "PartnerHat") ?? "")
        partnerAccessory = CatAccessory.saved(Self.readString(d, "PartnerAccessory") ?? "")
        if let rawFreq = Self.readString(d, "DuoFrequency"),
           let freq = DuoActivityFrequency(rawValue: rawFreq) {
            duoFrequency = freq
        } else {
            duoFrequency = .normal
        }
        if let rawSpacing = Self.readString(d, "DuoSpacing"),
           let spacing = DuoSpacing(rawValue: rawSpacing) {
            duoSpacing = spacing
        } else {
            duoSpacing = .balanced
        }
        totalPetCount = max(0, Self.readInt(d, "PetCount", default: 0))
        autoCheckUpdates = Self.readBool(d, "AutoCheckUpdates", default: true)
        autoRestartOnUpdate = Self.readBool(d, "AutoRestartOnUpdate", default: true)
        if let rawXmas = Self.readString(d, "ChristmasMode"),
           let mode = ChristmasMode(rawValue: rawXmas) {
            christmasMode = mode
        } else {
            christmasMode = .auto
        }
        christmasSnow = Self.readBool(d, "ChristmasSnow", default: true)
        christmasDeskDecor = Self.readBool(d, "ChristmasDeskDecor", default: true)
        christmasInteractions = Self.readBool(d, "ChristmasInteractions", default: true)
        lastAutoChristmasDressYear = Self.readInt(d, "LastAutoChristmasDressYear", default: 0)
        if let savedPrizes = Self.readObject(d, "UnlockedChristmasGiftPrizes") as? [Int] {
            unlockedGiftPrizes = Set(savedPrizes)
        } else if let savedNums = Self.readObject(d, "UnlockedChristmasGiftPrizes") as? [NSNumber] {
            unlockedGiftPrizes = Set(savedNums.map(\.intValue))
        } else {
            unlockedGiftPrizes = []
        }
        hasShownWelcomeGuide = Self.readBool(d, "HasShownWelcomeGuideV1", default: false)
        refreshSeasonalState()
    }
}

// MARK: - Spring Primitives

struct Spring1D {
    var value: CGFloat
    var velocity: CGFloat = 0
    var target: CGFloat

    init(_ initial: CGFloat) {
        self.value = initial
        self.target = initial
    }

    mutating func step(dt: CGFloat, stiffness: CGFloat = 260, damping: CGFloat = 22) {
        if abs(target - value) < 0.0005 && abs(velocity) < 0.002 {
            value = target
            velocity = 0
            return
        }
        let force = (target - value) * stiffness
        let damp = velocity * damping
        velocity += (force - damp) * dt
        value += velocity * dt
        if abs(target - value) < 0.0005 && abs(velocity) < 0.002 {
            value = target
            velocity = 0
        }
    }
}

struct Spring2D {
    var x: Spring1D
    var y: Spring1D

    init(_ pt: CGPoint) {
        self.x = Spring1D(pt.x)
        self.y = Spring1D(pt.y)
    }

    var point: CGPoint { CGPoint(x: x.value, y: y.value) }
    var target: CGPoint {
        get { CGPoint(x: x.target, y: y.target) }
        set { x.target = newValue.x; y.target = newValue.y }
    }

    mutating func step(dt: CGFloat, stiffness: CGFloat = 340, damping: CGFloat = 25) {
        x.step(dt: dt, stiffness: stiffness, damping: damping)
        y.step(dt: dt, stiffness: stiffness, damping: damping)
    }
}

// MARK: - Particles

struct FloatingKeycap {
    let id: Int
    let label: String
    var position: CGPoint
    var velocity: CGPoint
    var age: CGFloat = 0
    let lifetime: CGFloat = 1.25
    var rotation: CGFloat
}

struct PurrSparkle {
    var position: CGPoint
    var velocity: CGPoint
    var age: CGFloat = 0
    let lifetime: CGFloat = 0.9
    let isSleepZ: Bool
}

struct MusicNoteParticle {
    var position: CGPoint
    var velocity: CGPoint
    var age: CGFloat = 0
    let lifetime: CGFloat = 1.45
    let isDoubleNote: Bool
}

struct ScriptedFrameInput {
    var now: CFTimeInterval
    var activeKeys: Set<PhysicalKey>
    var orderedKeys: [PhysicalKey]
    var mouseScreenPos: CGPoint
    var mouseVelocity: CGVector
    var leftMouseDown: Bool
    var rightMouseDown: Bool
    var lastMouseMoveTime: CFTimeInterval
    var lastMouseClickTime: CFTimeInterval
    var lastKeyActivityTime: CFTimeInterval
}

enum SoloPlayKind: Int, CaseIterable {
    case yarnBall
    case pawLick
    case bigStretch
    case tailChase
    case butterflyChase
    case happyWave
    case snackMunch
    case bellyUpCute
    case noseSnowflake
    case ornamentBat
    case giftUnwrap
}

// MARK: - Cat Physics & Procedural Animation State

final class CatPhysics {
    // Logical canvas dimensions
    static let canvasSize = CGSize(width: 360, height: 320)
    static let soloCanvasSize = CGSize(width: 360, height: 320)
    static var duoCanvasSize: CGSize {
        CGSize(width: 368.0 + CatSettings.shared.duoSpacing.points, height: 320.0)
    }
    static var activeCanvasSize: CGSize { CatSettings.shared.duoMode ? duoCanvasSize : soloCanvasSize }

    enum DuoRole {
        case solo, left, right
    }

    var duoRole: DuoRole = .solo
    /// `0` in Solo Mode; `-1` for left buddy, `+1` for right buddy in Duo Mode (set by `DuoEngine.step`).
    var soloSideSign: CGFloat = 0
    /// `nil` in Solo Mode (uses global input idle); in Duo Mode, `DuoEngine` sets independent per-buddy idle seconds.
    var roleIdleOverrideSeconds: CGFloat? = nil
    /// Gates spontaneous idle solo plays (`false` while a Duo interaction is active or partner is already `isSoloPlaying`).
    var allowAutonomousSoloPlay: Bool = true
    var mirrorTail: Bool { duoRole == .left }
    var phaseOffset: CGFloat = 0 {
        didSet {
            if abs(phaseOffset - oldValue) > 0.001 {
                tailPhase += (phaseOffset - oldValue)
                musicBeatPhase += (phaseOffset - oldValue) * 0.55
                nextBlinkTime = max(0.8, 3.2 + phaseOffset * 0.7)
            }
        }
    }

    // Duo-mode social interaction overrides (driven by DuoEngine)
    var duoPawOverride: (left: CGPoint?, right: CGPoint?) = (nil, nil)
    var duoBodyShiftOffset: CGFloat = 0
    var duoHeadYawOverride: CGFloat? = nil
    var duoHeadPitchOverride: CGFloat? = nil
    var duoHeadTiltOverride: CGFloat? = nil
    var duoEarFoldBoost: CGFloat = 0
    var duoAngerBoost: CGFloat = 0
    var duoHuntBoost: CGFloat = 0
    var duoSnuggleSquint: CGFloat = 0
    /// True when a Duo social interaction or snuggle nap suppresses idle pointer-pad paw resting.
    var duoSuppressPointerRest: Bool = false
    /// In duo mode, indicates whether `.space` is currently assigned to this buddy.
    var duoAssignedSpace: Bool = false
    var duoKeyOffsetX: CGFloat? = nil
    var duoWorldOffsetX: CGFloat? = nil

    /// Horizontal offset from this buddy's local coordinate frame to the shared keyboard/mouse frame.
    var localKeyOffsetX: CGFloat {
        if let override = duoKeyOffsetX { return override }
        let s = CatSettings.shared.duoSpacing.points
        switch duoRole {
        case .solo:  return 0
        case .left:  return 0.5 * s
        case .right: return -0.5 * s
        }
    }

    /// Horizontal offset of this buddy's local coordinate frame inside the world canvas.
    var worldOffsetX: CGFloat {
        if let override = duoWorldOffsetX { return override }
        let s = CatSettings.shared.duoSpacing.points
        switch duoRole {
        case .solo:  return 0
        case .left:  return 4.0
        case .right: return 4.0 + s
        }
    }

    private func localKeyboardPoint(for key: PhysicalKey) -> CGPoint {
        let pt = KeyboardLayout.canvasPoint(for: key)
        return CGPoint(x: pt.x + localKeyOffsetX, y: pt.y)
    }

    /// Scales typing foreleg excursion gently (~0.78x) for Munchkin Dobby so his adorable short
    /// dwarf forelegs stay crisp and proportional while typing.
    private func typingPawTarget(for key: PhysicalKey, rest: CGPoint) -> CGPoint {
        let raw = localKeyboardPoint(for: key)
        guard assignedCoat == .munchkinDobby else { return raw }
        let reachScale: CGFloat = 0.78
        return CGPoint(
            x: rest.x + (raw.x - rest.x) * reachScale,
            y: rest.y + (raw.y - rest.y) * reachScale
        )
    }

    // Rest positions & 2.5D Magic Trackpad geometry
    static let seatAnchor = CGPoint(x: 184, y: 226)
    static let leftPawRest = CGPoint(x: 164, y: 235)
    static let rightPawRest = CGPoint(x: 204, y: 235)
    static let hindFootRest = CGPoint(x: 214, y: 234)
    static let mouseBaseCenter = CGPoint(x: 78, y: 258)
    static let trackpadBaseCenter = CGPoint(x: 76, y: 255)

    /// 2.5D Magic Trackpad quad point in shared desk coordinates (`u` = 0...1 left-to-right, `v` = 0...1 top-to-bottom),
    /// centered at `trackpadBaseCenter` (76, 255) beside the 65% mechanical keyboard without overlapping its chassis.
    static func trackpadQuadPoint(u: CGFloat, v: CGFloat) -> CGPoint {
        let tl = CGPoint(x: 56.5, y: 237.0)
        let tr = CGPoint(x: 98.5, y: 240.5)
        let bl = CGPoint(x: 52.5, y: 269.5)
        let br = CGPoint(x: 96.5, y: 273.0)
        let topX = tl.x + (tr.x - tl.x) * u
        let topY = tl.y + (tr.y - tl.y) * u
        let botX = bl.x + (br.x - bl.x) * u
        let botY = bl.y + (br.y - bl.y) * u
        return CGPoint(x: topX + (botX - topX) * v, y: topY + (botY - topY) * v)
    }

    /// Maps normalized screen cursor coordinates (`screenX` in 0...1 left-to-right, `fromTop` in 0...1 top-to-bottom)
    /// onto the interior of the Magic Trackpad glass from the cat's side of the desk.
    static func trackpadTouch(screenX: CGFloat, fromTop: CGFloat) -> CGPoint {
        let clampedX = max(0, min(1, screenX))
        let clampedY = max(0, min(1, fromTop))
        return trackpadQuadPoint(u: 0.78 - clampedX * 0.56, v: 0.78 - clampedY * 0.56)
    }

    private static var cachedScreenFrame: CGRect = .zero
    private static var lastScreenLookupTime: CFTimeInterval = 0

    private static func screenFrame(containing pt: CGPoint, now: CFTimeInterval) -> CGRect {
        if cachedScreenFrame.width > 1 && cachedScreenFrame.contains(pt) && (now - lastScreenLookupTime) < 2.0 {
            return cachedScreenFrame
        }
        lastScreenLookupTime = now
        if let hit = NSScreen.screens.first(where: { $0.frame.contains(pt) })?.frame {
            cachedScreenFrame = hit
            return hit
        }
        let fallback = NSScreen.main?.frame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        cachedScreenFrame = fallback
        return fallback
    }

    // Springs
    var leftPaw = Spring2D(leftPawRest)
    var rightPaw = Spring2D(rightPawRest)
    var hindFoot = Spring2D(hindFootRest)
    var hindFootActive = Spring1D(0) // 0 = tucked, 1 = kicking 3rd key
    var tailTip = Spring2D(CGPoint(x: 275, y: 196))
    var tailTyping = Spring1D(0)
    var tailFlick = Spring2D(.zero)
    var tailCurl = Spring1D(0)
    var tailAgility = Spring1D(0)
    private var tailFlickHold: CGFloat = 0
    private var tailFlickCooldown: CGFloat = 0
    // Keyboard marquee: normalized position (0..1) of the light head, plus its speed boost.
    var marqueePhase: CGFloat = 0
    var marqueeBoost = Spring1D(0)

    var bodyShiftX = Spring1D(0)
    var bodyTilt = Spring1D(0)       // radians
    var bodySquash = Spring1D(1.0)
    var headTilt = Spring1D(0)       // radians (roll)
    var headYaw = Spring1D(0)        // -1 (turn left) ... +1 (turn right)
    var headPitch = Spring1D(0)      // -1 (look up)   ... +1 (look down)
    var headOffsetY = Spring1D(0)
    var earFold = Spring1D(0)        // 0 = alert, 1 = relaxed petting ears
    var earTwitch = Spring1D(0)

    var eyeGaze = Spring2D(.zero)    // normalized [-1..1, -1..1]
    var pupilScale = Spring1D(1.0)
    var huntIntensity = Spring1D(0)  // 0 = normal slit pupils, 1 = full hunting crouch + big round boba pupils!
    var scruffDrag = Spring1D(0)     // 0 = seated, 1 = picked up by neck scruff
    var scruffSwing = Spring1D(0)    // pendulum sway while dragged horizontally
    var scruffSwingY = Spring1D(0)   // vertical drag inertia while lifted up/down
    var scruffTailSwing = Spring1D(0) // secondary tail whip inertia while dragged horizontally
    var scruffDizzyIntensity = Spring1D(0) // 0 = clear, 1 = shake-dizzy spiral eyes (no collapse)
    var lieIntensity = Spring1D(0)   // 0 = sitting, 1 = lying cozily on keyboard while idle
    var angerIntensity = Spring1D(0) // 0 = calm, 1 = angry from very fast typing
    var dizzyIntensity = Spring1D(0) // 0 = clear, 1 = dizzy spiral eyes + slumped beside keyboard
    private(set) var dizzyPhase: CGFloat = 0
    private var isScruffDragging = false
    private var scruffDragDx: CGFloat = 0
    private var scruffDragDy: CGFloat = 0
    private var scruffShakeDuration: CGFloat = 0
    private var scruffLastSign: CGFloat = 0
    private var scruffReversalCount: Int = 0
    private var scruffLastReversalTime: CFTimeInterval = 0
    private var scruffDizzyTimer: CGFloat = 0
    private var highKpmSustainedDuration: CGFloat = 0
    private var angerEpisodeTimer: CGFloat = 0
    private var angerCooldown: CGFloat = 0
    private var fastMouseDuration: CGFloat = 0
    private var dizzyTimer: CGFloat = 0
    var mouseOffset = Spring2D(.zero)
    var mousePressLeft = Spring1D(0)
    var mousePressRight = Spring1D(0)
    var mousePressMiddle = Spring1D(0)
    private(set) var isTrackpadActive = false
    var trackpadNib = Spring2D(CatPhysics.trackpadBaseCenter)

    // Music headphones & beat vibe
    var musicHeadphoneIntensity = Spring1D(0)
    private(set) var musicBeatPhase: CGFloat = 0
    var musicNotes: [MusicNoteParticle] = []
    private var musicNoteCooldown: CGFloat = 0.6

    // Paw mode flags (for crisp outline & posture rendering)
    private(set) var leftPawOnMouse = false
    private(set) var leftPawTyping = false
    private(set) var rightPawTyping = false

    // Keycap glow & press depths
    var keyGlow: [PhysicalKey: CGFloat] = [:]
    var floatingKeycaps: [FloatingKeycap] = []
    var sparkles: [PurrSparkle] = []
    private var nextBadgeID = 1
    private var badgeCascadeIndex = 0
    private var lastBadgeTime: CFTimeInterval = 0

    // Time & blink
    private(set) var time: CGFloat = 0
    private(set) var tailPhase: CGFloat = 0
    private var nextBlinkTime: CGFloat = 3.2
    private var blinkProgress: CGFloat = 0 // 0 = open, 1 = closed
    private(set) var isBlinking = false
    private var blinkTimer: CGFloat = 0

    // Petting state
    private(set) var petHeadIntensity: CGFloat = 0  // 0..1 -> happy closed lime lines
    private(set) var petBodyIntensity: CGFloat = 0  // 0..1 -> blissful half-squint
    var totalPetSessions: Int { CatSettings.shared.totalPetCount }
    private var petStrokeAccumulator: CGFloat = 0
    private var lastPetTime: CFTimeInterval = 0
    private var isCurrentlyPetting = false
    private var petCursorCanvasPos: CGPoint = .zero
    private var petSparkleCooldown: CGFloat = 0

    // Sleepy idle state
    private(set) var sleepiness: CGFloat = 0 // 0 = awake, 1 = napping
    private(set) var yawnAmount: CGFloat = 0 // 0 = closed, 1 = peak wide yawn before sleep
    private var yawnTimer: CGFloat = 0
    private(set) var isYawning = false
    private var hasYawnedThisIdle = false
    private var sleepZCooldown: CGFloat = 0
    private var sleepZsSpawned: Int = 0

    // Solo double-click / body-stroke playful interaction state
    private static let universalSoloPlayKinds: [SoloPlayKind] = [
        .yarnBall, .pawLick, .bigStretch, .tailChase, .butterflyChase, .happyWave
    ]
    private static let christmasSoloPlayKinds: [SoloPlayKind] = [
        .noseSnowflake, .ornamentBat, .giftUnwrap
    ]
    private var isSyncingSettingsCoat = false
    private var hasExplicitAssignedCoat = false
    var assignedCoat: CatCoatTheme = .classicBlack {
        didSet {
            if !isSyncingSettingsCoat {
                hasExplicitAssignedCoat = true
            }
            if assignedCoat != oldValue {
                handleAssignedCoatChanged(from: oldValue, to: assignedCoat)
            }
        }
    }
    private var isSyncingSettingsHat = false
    private var hasExplicitAssignedHat = false
    var assignedHat: CatHat = .none {
        didSet {
            if !isSyncingSettingsHat {
                hasExplicitAssignedHat = true
            }
        }
    }
    private var isSyncingSettingsAccessory = false
    private var hasExplicitAssignedAccessory = false
    var assignedAccessory: CatAccessory = .none {
        didSet {
            if !isSyncingSettingsAccessory {
                hasExplicitAssignedAccessory = true
            }
            if assignedAccessory == .none {
                accessoryJigglePhase = 0
            }
        }
    }
    private(set) var accessoryJigglePhase: CGFloat = 0
    private(set) var bellyUpBlend: CGFloat = 0
    private(set) var snackMunchPhase: CGFloat = 0
    private(set) var snackCheekPuff: CGFloat = 0
    private(set) var crossEyeAmount: CGFloat = 0
    private(set) var giftPrizeKind: ChristmasGiftPrize = .tunaCan
    private(set) var giftPounceTimer: CGFloat = 0
    private var giftPounceDuration: CGFloat = 0.55
    private var giftPounceUnwrapped: Bool = false
    private var giftPounceGlanceOnly: Bool = false
    private var giftPounceUseRightPaw: Bool = true
    private var giftPounceLocalTarget: CGPoint = CGPoint(x: 248, y: 264)
    private(set) var milkeeExclusiveIntroRemaining: Int = 0
    var isDuoInteractionActive: Bool = false

    private var soloPlayTimer: CGFloat = 0
    private(set) var soloPlayKind: SoloPlayKind = .happyWave
    private(set) var soloPlayElapsed: CGFloat = 0
    private(set) var soloPlayDuration: CGFloat = 1.85
    var soloPlayProgress: CGFloat {
        soloPlayDuration > 0.01 ? max(0, min(1, soloPlayElapsed / soloPlayDuration)) : 0
    }
    private(set) var yarnBallPos: CGPoint = CGPoint(x: 184, y: 248)
    private(set) var yarnBallSpin: CGFloat = 0
    private(set) var butterflyPos: CGPoint = CGPoint(x: 184, y: 82)
    private(set) var butterflyWingPhase: CGFloat = 0
    private var soloPlayQueue: [SoloPlayKind] = [.yarnBall] + CatPhysics.universalSoloPlayKinds.filter { $0 != .yarnBall }.shuffled()
    private var bigStretchSprung = false
    private var snackMunchSparklesSpawned = false
    private var noseSnowflakeShook = false
    private var giftPoppedChimePlayed = false
    private var lastBellCollarChimeTime: CFTimeInterval = 0
    private var bellySparkleCooldown: CGFloat = 0
    private var autonomousSoloPlayCooldown: CGFloat = CGFloat.random(in: 45.0...85.0)
    private var lastSpontaneousMilkeeKind: SoloPlayKind = .bellyUpCute
    private var lastSpontaneousUniversalKind: SoloPlayKind = .happyWave
    private(set) var lastLocalInteractTime: CFTimeInterval = 0
    private(set) var lastOwnKeyTime: CFTimeInterval = 0
    var isSoloPlaying: Bool { soloPlayTimer > 0.01 }

    private var isPlushSleepyCoat: Bool {
        switch assignedCoat {
        case .silverShaded, .silverWuhua, .exoticMimi, .orangeWhite,
             .chinchillaYige, .goldenDatou, .ragdollTagore:
            return true
        case .tabbyMittens, .tabbyNaonao, .munchkinDobby, .siamese, .shorthair, .classicBlack:
            return false
        }
    }

    func setAutonomousSoloPlayCooldown(_ seconds: CGFloat) {
        autonomousSoloPlayCooldown = max(5.0, seconds)
    }

    func applySettingsCoat(_ coat: CatCoatTheme) {
        isSyncingSettingsCoat = true
        assignedCoat = coat
        isSyncingSettingsCoat = false
    }

    func applySettingsHat(_ hat: CatHat) {
        isSyncingSettingsHat = true
        assignedHat = hat
        isSyncingSettingsHat = false
    }

    func applySettingsAccessory(_ accessory: CatAccessory) {
        isSyncingSettingsAccessory = true
        assignedAccessory = accessory
        isSyncingSettingsAccessory = false
    }

    private func activeSoloPlayCandidates(includeMilkee: Bool) -> [SoloPlayKind] {
        var kinds = Self.universalSoloPlayKinds
        let settings = CatSettings.shared
        if settings.effectiveChristmasActive && settings.christmasInteractions {
            let allowLegacyGiftBox = ChristmasStageController.shared.giftPhase == .hidden
            for k in Self.christmasSoloPlayKinds {
                if k == .giftUnwrap && !allowLegacyGiftBox { continue }
                kinds.append(k)
            }
        }
        if includeMilkee {
            return [.snackMunch, .bellyUpCute] + kinds
        }
        return kinds
    }

    private func handleAssignedCoatChanged(from oldCoat: CatCoatTheme, to newCoat: CatCoatTheme) {
        if newCoat == .silverShaded {
            milkeeExclusiveIntroRemaining = 2
            soloPlayQueue = [.snackMunch, .bellyUpCute] + activeSoloPlayCandidates(includeMilkee: false).shuffled()
            autonomousSoloPlayCooldown = CGFloat.random(in: 45.0...85.0)
        } else {
            milkeeExclusiveIntroRemaining = 0
            soloPlayQueue.removeAll { $0 == .snackMunch || $0 == .bellyUpCute }
            if !(CatSettings.shared.effectiveChristmasActive && CatSettings.shared.christmasInteractions) {
                soloPlayQueue.removeAll { Self.christmasSoloPlayKinds.contains($0) }
            }
            if soloPlayQueue.isEmpty {
                let pool = activeSoloPlayCandidates(includeMilkee: false)
                soloPlayQueue = [.yarnBall] + pool.filter { $0 != .yarnBall }.shuffled()
            }
            if isSoloPlaying && (soloPlayKind == .snackMunch || soloPlayKind == .bellyUpCute) {
                cancelSoloPlay()
            }
        }
    }

    func cancelSoloPlay() {
        soloPlayTimer = 0
        soloPlayElapsed = 0
        bellyUpBlend = 0
        snackMunchPhase = 0
        snackCheekPuff = 0
        crossEyeAmount = 0
        noseSnowflakeShook = false
        giftPoppedChimePlayed = false
    }

    // Recent key memory so fast single taps linger visibly (~140ms)
    private var recentLeftKey: (key: PhysicalKey, time: CFTimeInterval)?
    private var recentRightKey: (key: PhysicalKey, time: CFTimeInterval)?
    private var lastTypedPoint: CGPoint?

    // Computed eye closure (0 = wide open, 0.55 = half squint, 1 = fully closed)
    var effectiveEyeClosure: CGFloat {
        let petClose = max(petHeadIntensity * 1.0, petBodyIntensity * 0.62)
        let snuggleClose = duoSnuggleSquint * 0.96
        let sleepClose = max(min(1.0, sleepiness * 1.15), min(1.0, yawnAmount * 1.05))
        let baseClosure = min(1.0, max(blinkProgress, max(petClose, max(snuggleClose, sleepClose))))
        if assignedCoat == .goldenDatou {
            let isStartled = scruffDrag.value > 0.15
                || huntIntensity.value > 0.25
                || angerIntensity.value > 0.25
                || dizzyIntensity.value > 0.15
                || giftPounceTimer > 0.01
            if !isStartled {
                return max(0.045, baseClosure)
            }
        }
        return baseClosure
    }

    var breathingOffset: CGFloat {
        if sleepiness >= 0.98 { return 0 }
        let damp = 1.0 - min(1.0, max(0.0, (sleepiness - 0.83) / 0.15))
        return sin(time * 2.1 + phaseOffset) * 1.6 * damp
    }

    /// Auto-pause keyboard marquee once sleepy/idle so it never burns CPU unattended.
    var isMarqueeAnimating: Bool {
        CatSettings.shared.keyboardMarquee && sleepiness < 0.35
    }

    /// True when the cat is deeply asleep in a completely still ball and needs zero redraws until input.
    var isDeeplySettled: Bool {
        !isMarqueeAnimating
            && !isSoloPlaying
            && giftPounceTimer <= 0.005
            && bellyUpBlend <= 0.005 && snackCheekPuff <= 0.005 && accessoryJigglePhase <= 0.005
            && crossEyeAmount <= 0.005
            && keyGlow.isEmpty && floatingKeycaps.isEmpty && sparkles.isEmpty
            && musicHeadphoneIntensity.value <= 0.01 && musicNotes.isEmpty
            && !isBlinking && !isYawning && petHeadIntensity <= 0.01 && petBodyIntensity <= 0.01
            && huntIntensity.value <= 0.01 && scruffDrag.value <= 0.01 && scruffDizzyIntensity.value <= 0.01
            && angerIntensity.value <= 0.01 && dizzyIntensity.value <= 0.01
            && duoSnuggleSquint <= 0.01 && duoHuntBoost <= 0.01 && duoAngerBoost <= 0.01
            && duoPawOverride.left == nil && duoPawOverride.right == nil
            && sleepiness >= 0.98 && lieIntensity.value >= 0.98
    }

    /// True when eyes should draw the signature glowing lime horizontal closed-eye lines
    var isHappyClosedEyes: Bool {
        petHeadIntensity > 0.45 || duoSnuggleSquint > 0.55
    }

    var isBlissfulSquint: Bool {
        (petBodyIntensity > 0.35 || duoSnuggleSquint > 0.25) && !isHappyClosedEyes
    }

    // MARK: - Input Hooks

    /// Gently wakes this buddy from sleep (used in duo mode when partner interacts or mouse clicks).
    func wakeGently() {
        if sleepiness > 0.15 {
            earTwitch.velocity += (duoRole == .right ? 2.4 : -2.4)
        }
        sleepiness = 0
        isYawning = false
        hasYawnedThisIdle = false
    }

    /// Triggered on solo double-click or body stroke: rotates through playful solo animations without repeats!
    /// Milkee (`silverShaded`) gets two exclusive signature plays (`.snackMunch` & `.bellyUpCute`) queued first!
    func triggerSoloPlayInteraction() {
        if duoRole == .solo && !hasExplicitAssignedCoat {
            applySettingsCoat(CatSettings.shared.coatTheme)
        }
        if duoRole == .solo && !hasExplicitAssignedHat {
            applySettingsHat(CatSettings.shared.hat)
        }
        if duoRole == .solo && !hasExplicitAssignedAccessory {
            applySettingsAccessory(CatSettings.shared.accessory)
        }

        let christmasPlaysActive = CatSettings.shared.effectiveChristmasActive && CatSettings.shared.christmasInteractions
        if !christmasPlaysActive {
            soloPlayQueue.removeAll { Self.christmasSoloPlayKinds.contains($0) }
        }

        if assignedCoat == .silverShaded {
            if soloPlayQueue.isEmpty {
                var nextBatch = activeSoloPlayCandidates(includeMilkee: true).shuffled()
                if nextBatch.first == soloPlayKind, nextBatch.count > 1 {
                    nextBatch.swapAt(0, nextBatch.count - 1)
                }
                soloPlayQueue = nextBatch
            }
            if milkeeExclusiveIntroRemaining > 0 {
                milkeeExclusiveIntroRemaining -= 1
            }
        } else {
            soloPlayQueue.removeAll { $0 == .snackMunch || $0 == .bellyUpCute }
            if soloPlayQueue.isEmpty {
                var nextBatch = activeSoloPlayCandidates(includeMilkee: false).shuffled()
                if nextBatch.first == soloPlayKind, nextBatch.count > 1 {
                    nextBatch.swapAt(0, nextBatch.count - 1)
                }
                soloPlayQueue = nextBatch
            }
        }

        let kind = soloPlayQueue.removeFirst()
        lastLocalInteractTime = CACurrentMediaTime()
        startSoloPlay(kind)
    }

    private func startAutonomousSoloPlay() {
        let activeUniversal = activeSoloPlayCandidates(includeMilkee: false)
        let nextKind: SoloPlayKind
        if assignedCoat == .silverShaded {
            if Double.random(in: 0..<1) < 0.65 {
                nextKind = (lastSpontaneousMilkeeKind == .snackMunch) ? .bellyUpCute : .snackMunch
                lastSpontaneousMilkeeKind = nextKind
            } else {
                let candidates = activeUniversal.filter { $0 != soloPlayKind }
                nextKind = candidates.randomElement() ?? .yarnBall
            }
        } else {
            let candidates = activeUniversal.filter { $0 != lastSpontaneousUniversalKind && $0 != soloPlayKind }
            nextKind = candidates.randomElement()
                ?? activeUniversal.filter { $0 != lastSpontaneousUniversalKind }.randomElement()
                ?? .yarnBall
            lastSpontaneousUniversalKind = nextKind
        }
        startSoloPlay(nextKind)
    }

    /// Triggers the festive Christmas blind-box surprise on desk immediately.
    func triggerChristmasGiftNow() {
        wakeGently()
        if isSoloPlaying {
            cancelSoloPlay()
        }
        lastLocalInteractTime = CACurrentMediaTime()
        ChristmasStageController.shared.spawnInteractiveGift()
        triggerGiftPounce(unwrapped: false, prize: nil)
        if ChristmasStageController.shared.activeSkyEvent == nil {
            ChristmasStageController.shared.triggerSleighFlybyIfFestive(force: Double.random(in: 0..<1) < 0.35)
        }
    }

    /// Playful paw pounce & happy boba-pupil reaction when the user clicks the interactive
    /// Christmas blind box or taps the resting desk keepsake.
    func triggerGiftPounce(unwrapped: Bool, prize: ChristmasGiftPrize? = nil) {
        wakeGently()
        lastLocalInteractTime = CACurrentMediaTime()
        if isSoloPlaying && (soloPlayKind == .giftUnwrap || soloPlayKind == .bellyUpCute) {
            cancelSoloPlay()
        }
        if let prize {
            giftPrizeKind = prize
        }

        let isDuo = (duoRole != .solo)
        let stageRect = CGRect(
            origin: .zero,
            size: isDuo ? CatPhysics.duoCanvasSize : CatPhysics.soloCanvasSize
        )
        let anchor = ChristmasStageController.shared.giftAnchorPoint(in: stageRect, isDuo: isDuo)
        let localGiftX = anchor.x - worldOffsetX
        let useRightPaw = (localGiftX >= CatPhysics.seatAnchor.x)
        let clampedX: CGFloat = useRightPaw
            ? max(CatPhysics.rightPawRest.x - 16.0, min(CatPhysics.rightPawRest.x + 56.0, localGiftX - 18.0))
            : max(CatPhysics.leftPawRest.x - 46.0, min(CatPhysics.leftPawRest.x + 16.0, localGiftX + 18.0))
        let clampedY = max(218.0, min(264.0, anchor.y - 44.0))
        giftPounceLocalTarget = CGPoint(x: clampedX, y: clampedY)
        giftPounceUseRightPaw = useRightPaw
        giftPounceUnwrapped = unwrapped
        giftPounceGlanceOnly = false
        giftPounceDuration = unwrapped ? 0.85 : 0.52
        giftPounceTimer = giftPounceDuration

        // Expressive kinetic squash, ear perk, and boba-pupil burst
        let isRare = prize?.isSecretRare ?? false
        bodySquash.velocity -= unwrapped ? (isRare ? 2.6 : 2.1) : 1.4
        earTwitch.velocity += unwrapped ? 5.2 : 3.6
        headOffsetY.velocity -= unwrapped ? 24.0 : 9.0
        pupilScale.target = unwrapped ? (isRare ? 1.32 : 1.26) : 1.22
        if assignedAccessory != .none {
            accessoryJigglePhase = max(accessoryJigglePhase, unwrapped ? 0.55 : 0.35)
        }

        if unwrapped {
            leftPaw.y.velocity -= 105
            rightPaw.y.velocity -= 105
            petHeadIntensity = max(petHeadIntensity, isRare ? 0.72 : 0.52)
            let headX = CatPhysics.seatAnchor.x + bodyShiftX.value
            let headY = 86.0 + headOffsetY.value
            let offsets: [(dx: CGFloat, dy: CGFloat, vx: CGFloat, vy: CGFloat)] = isRare
                ? [(-38, 4, -18, -32), (-18, -12, -8, -40), (0, -18, 0, -44), (18, -12, 8, -40), (38, 4, 18, -32)]
                : [(-34, 4, -14, -28), (0, -14, 0, -34), (34, 4, 14, -28)]
            for o in offsets {
                sparkles.append(PurrSparkle(
                    position: CGPoint(x: headX + o.dx, y: headY + o.dy),
                    velocity: CGPoint(x: o.vx, y: o.vy),
                    isSleepZ: false
                ))
            }
            if isRare {
                ChristmasStageController.shared.triggerSleighFlybyIfFestive(force: true)
            }
        } else if useRightPaw {
            rightPaw.y.velocity -= 62
        } else {
            leftPaw.y.velocity -= 62
        }
    }

    /// Gentle curious glance toward the desk gift box (used by the partner buddy in Duo Mode).
    func triggerGiftGlance(excited: Bool) {
        wakeGently()
        lastLocalInteractTime = CACurrentMediaTime()
        let stageRect = CGRect(origin: .zero, size: CatPhysics.duoCanvasSize)
        let anchor = ChristmasStageController.shared.giftAnchorPoint(in: stageRect, isDuo: true)
        giftPounceLocalTarget = CGPoint(x: anchor.x - worldOffsetX, y: anchor.y - 36.0)
        giftPounceUnwrapped = excited
        giftPounceGlanceOnly = true
        giftPounceDuration = excited ? 0.80 : 0.55
        giftPounceTimer = giftPounceDuration
        earTwitch.velocity -= excited ? 4.2 : 2.8
        pupilScale.target = excited ? 1.24 : 1.16
    }

    private func startSoloPlay(_ kind: SoloPlayKind) {
        sleepiness = 0
        isYawning = false
        hasYawnedThisIdle = false
        dizzyTimer = 0
        bigStretchSprung = false
        snackMunchSparklesSpawned = false
        noseSnowflakeShook = false
        giftPoppedChimePlayed = false
        bellySparkleCooldown = 0.28
        bellyUpBlend = 0
        snackMunchPhase = 0
        snackCheekPuff = 0
        crossEyeAmount = 0

        soloPlayKind = kind

        switch kind {
        case .yarnBall:       soloPlayDuration = 3.8
        case .pawLick:        soloPlayDuration = 3.2
        case .bigStretch:     soloPlayDuration = 3.0
        case .tailChase:      soloPlayDuration = 3.2
        case .butterflyChase: soloPlayDuration = 3.5
        case .happyWave:      soloPlayDuration = 2.0
        case .snackMunch:     soloPlayDuration = 3.6
        case .bellyUpCute:    soloPlayDuration = 4.2
        case .noseSnowflake:  soloPlayDuration = 3.2
        case .ornamentBat:    soloPlayDuration = 3.8
        case .giftUnwrap:     soloPlayDuration = 4.0
        }

        soloPlayElapsed = 0
        soloPlayTimer = soloPlayDuration
        autonomousSoloPlayCooldown = CGFloat.random(in: 45.0...85.0)
        let outwardBias: CGFloat = (soloSideSign != 0) ? (soloSideSign * 16.0) : 0.0

        switch kind {
        case .yarnBall:
            yarnBallPos = CGPoint(x: 184.0 + outwardBias, y: 248.0)
            yarnBallSpin = 0
            bodySquash.velocity -= 1.2
            earTwitch.velocity += 3.2

        case .pawLick:
            earTwitch.velocity += 2.0
            petBodyIntensity = max(petBodyIntensity, 0.72)

        case .bigStretch:
            bodySquash.velocity -= 1.0
            earTwitch.velocity += 1.8

        case .tailChase:
            earTwitch.velocity += 3.8
            tailFlick.x.velocity += 120

        case .butterflyChase:
            butterflyPos = CGPoint(x: 184.0 + outwardBias, y: 74.0)
            butterflyWingPhase = 0
            headOffsetY.velocity -= 18
            earTwitch.velocity += 3.5

        case .happyWave:
            // Joyful body bounce, ear perk, and upward paw hop impulse
            bodySquash.velocity -= 2.2
            headOffsetY.velocity -= 35
            earTwitch.velocity += 4.5
            leftPaw.y.velocity -= 115
            rightPaw.y.velocity -= 115

            // Happy closed-eye smile boost
            petHeadIntensity = max(petHeadIntensity, 0.85)

            // Spawn 3 cheerful sparkles around the head
            let headX = CatPhysics.seatAnchor.x + bodyShiftX.value
            let headY = 86 + headOffsetY.value
            let offsets: [(dx: CGFloat, dy: CGFloat, vx: CGFloat, vy: CGFloat)] = [
                (-36, 4, -14, -28),
                (0, -14, 0, -34),
                (36, 4, 14, -28)
            ]
            for o in offsets {
                sparkles.append(PurrSparkle(
                    position: CGPoint(x: headX + o.dx + CGFloat.random(in: -4...4), y: headY + o.dy + CGFloat.random(in: -4...4)),
                    velocity: CGPoint(x: o.vx + CGFloat.random(in: -4...4), y: o.vy + CGFloat.random(in: -4...4)),
                    isSleepZ: false
                ))
            }

        case .snackMunch:
            // Milkee eagerly scoops a pawful of kibble to its mouth, chewing happily with puffed cheeks!
            bodySquash.velocity -= 1.5
            earTwitch.velocity += 3.4
            rightPaw.y.velocity -= 65
            petBodyIntensity = max(petBodyIntensity, 0.76)
            snackMunchPhase = 0.35
            snackCheekPuff = 0.16

        case .bellyUpCute:
            // Milkee rolls cozily onto its back exposing its fluffy white belly, wiggling all 4 paws!
            bodySquash.velocity -= 1.6
            earTwitch.velocity += 3.6
            tailAgility.target = 1.0
            let headX = CatPhysics.seatAnchor.x + bodyShiftX.value
            for dx: CGFloat in [-28, 28] {
                sparkles.append(PurrSparkle(
                    position: CGPoint(x: headX + dx + CGFloat.random(in: -4...4), y: 94 + CGFloat.random(in: -4...4)),
                    velocity: CGPoint(x: dx * 0.35, y: -26),
                    isSleepZ: false
                ))
            }

        case .noseSnowflake:
            earTwitch.velocity += 2.2

        case .ornamentBat:
            earTwitch.velocity += 2.8
            bodySquash.velocity -= 0.9

        case .giftUnwrap:
            giftPrizeKind = ChristmasGiftPrize.allCases.randomElement() ?? .tunaCan
            giftPoppedChimePlayed = false
            ChristmasStageController.shared.triggerSleighFlybyIfFestive(force: false)
            earTwitch.velocity += 2.6
            bodySquash.velocity -= 1.0
        }
    }

    /// Records keycap glow and floating keycap badge on the primary keyboard canvas without triggering this buddy's paws.
    func recordExternalKeyGlowAndBadge(_ key: PhysicalKey, at timestamp: CFTimeInterval? = nil) {
        let now = timestamp ?? CACurrentMediaTime()
        let vk = key.visualKey
        keyGlow[vk] = 1.0
        if CatSettings.shared.showKeyBadges {
            let rawPt = KeyboardLayout.canvasPoint(for: vk)
            let label = InputEngine.shared.localizedKeyLabel(for: key)
            spawnFloatingKeycap(label: label, near: rawPt, now: now)
        }
    }

    func triggerKeyDown(_ key: PhysicalKey, at timestamp: CFTimeInterval? = nil, spawnBadge: Bool = true) {
        let now = timestamp ?? CACurrentMediaTime()
        lastOwnKeyTime = now
        lastLocalInteractTime = now
        let vk = key.visualKey
        keyGlow[vk] = 1.0

        let rawPt = KeyboardLayout.canvasPoint(for: vk)
        let localPt = localKeyboardPoint(for: vk)
        lastTypedPoint = localPt

        // Snap memory to the appropriate paw with lively bounce velocity
        let useLeftPaw: Bool
        if duoRole == .solo {
            let active = InputEngine.shared.activeKeys
            let leftHeld = active.contains { $0.prefersLeftPaw }
            let rightHeld = active.contains { !$0.prefersLeftPaw }
            if key.prefersLeftPaw {
                useLeftPaw = true
            } else if !rightHeld || !leftHeld {
                useLeftPaw = false
            } else {
                useLeftPaw = false
            }
        } else if duoRole == .left {
            useLeftPaw = !leftPawOnMouse && localPt.x < CatPhysics.seatAnchor.x
        } else {
            useLeftPaw = localPt.x < CatPhysics.seatAnchor.x
        }

        if useLeftPaw {
            recentLeftKey = (vk, now)
            leftPaw.y.velocity -= 58
        } else {
            recentRightKey = (vk, now)
            rightPaw.y.velocity -= 58
        }

        // Expressive micro-reactions
        bodySquash.velocity -= 1.3
        earTwitch.velocity += (useLeftPaw ? -3.8 : 3.8)
        headTilt.velocity += (useLeftPaw ? -1.4 : 1.4)
        pupilScale.target = 1.16
        if assignedAccessory != .none {
            accessoryJigglePhase = max(accessoryJigglePhase, 0.28)
        }

        // Wake up immediately & roll smoothly upright if typing interrupts bellyUpCute
        sleepiness = 0
        if isSoloPlaying && soloPlayKind == .bellyUpCute && soloPlayTimer > 0.45 {
            soloPlayTimer = 0.45
            soloPlayElapsed = max(soloPlayElapsed, soloPlayDuration - 0.45)
        }

        // Spawn floating keycap badge (in shared keyboard coordinates)
        if spawnBadge && CatSettings.shared.showKeyBadges {
            let label = InputEngine.shared.localizedKeyLabel(for: key)
            spawnFloatingKeycap(label: label, near: rawPt, now: now)
        }
    }

    func triggerMouseClick(button: Int, isDown: Bool) {
        sleepiness = 0
        if isDown {
            let now = CACurrentMediaTime()
            lastLocalInteractTime = now
            let usesTrackpad = CatSettings.shared.effectiveUsesTrackpad
            if button == 0 {
                mousePressLeft.target = 1.0
                leftPaw.y.velocity += usesTrackpad ? 95 : 130
            } else if button == 2 {
                mousePressMiddle.target = 1.0
                leftPaw.y.velocity += usesTrackpad ? 88 : 115
            } else {
                mousePressRight.target = 1.0
                leftPaw.y.velocity += usesTrackpad ? 85 : 110
            }
            pupilScale.target = 1.12
            earTwitch.velocity -= 2.2
            if CatSettings.shared.showKeyBadges {
                let label = button == 0 ? L10n.mouseLeft : (button == 1 ? L10n.mouseRight : L10n.mouseMiddle)
                let baseCenter = usesTrackpad ? CatPhysics.trackpadBaseCenter : CatPhysics.mouseBaseCenter
                let pt = CGPoint(
                    x: baseCenter.x + mouseOffset.point.x,
                    y: baseCenter.y + mouseOffset.point.y - 6
                )
                spawnFloatingKeycap(label: label, near: pt, now: now)
            }
        } else {
            if button == 0 { mousePressLeft.target = 0 }
            else if button == 2 { mousePressMiddle.target = 0 }
            else { mousePressRight.target = 0 }
        }
    }

    /// Called by OverlayWindow when the user drags the cat window (triggers scruff-pickup posture!).
    func setDragging(_ dragging: Bool, dragDx: CGFloat = 0, dragDy: CGFloat = 0) {
        isScruffDragging = dragging
        if dragging {
            lastLocalInteractTime = CACurrentMediaTime()
            scruffDragDx = dragDx
            scruffDragDy = dragDy
            sleepiness = 0
            dizzyTimer = 0
            fastMouseDuration = 0
            if isSoloPlaying {
                cancelSoloPlay()
            }

            // Detect rapid horizontal shake reversals while dragging
            if abs(dragDx) >= 4.0 {
                let sign: CGFloat = dragDx > 0 ? 1.0 : -1.0
                let now = CACurrentMediaTime()
                if scruffLastSign != 0 && sign != scruffLastSign {
                    if now - scruffLastReversalTime < 0.45 {
                        scruffReversalCount += 1
                        ChristmasStageController.shared.recordCatShake(
                            at: CGPoint(x: CatPhysics.seatAnchor.x + worldOffsetX, y: 126)
                        )
                    } else {
                        scruffReversalCount = 1
                    }
                    scruffLastReversalTime = now
                }
                scruffLastSign = sign
            }
        } else {
            scruffDragDx = 0
            scruffDragDy = 0
            scruffShakeDuration = 0
            scruffLastSign = 0
            scruffReversalCount = 0
            // Cute soft squash bounce when set back down
            bodySquash.velocity -= 1.8
        }
    }

    /// Called by the overlay window when cursor hovers near the cat's tail: whips away flexibly!
    func updateTailHover(canvasPoint cp: CGPoint?) {
        guard let cp, tailTyping.value < 0.25 else { return }
        let seatX = CatPhysics.seatAnchor.x + bodyShiftX.value
        let seatY = CatPhysics.seatAnchor.y
        let hunt = max(0, min(1, huntIntensity.value))
        let agility = max(0, min(1, tailAgility.value))
        let wag1 = sin(tailPhase) * (8.0 + hunt * 5.5 + agility * 4.0)
        let wag2 = cos(tailPhase * 1.3) * (6.0 + hunt * 4.5 + agility * 3.5)
        let huntDrop = hunt * 14.0
        let fx = tailFlick.point.x
        let fy = tailFlick.point.y
        let curl = tailCurl.value

        var root = CGPoint(x: seatX + 34, y: seatY - 6)
        var c1 = CGPoint(x: seatX + 64 + fx * 0.25, y: seatY + 2 + wag1 * 0.35 + huntDrop * 0.4 + fy * 0.22 + curl * 0.35)
        var c2 = CGPoint(x: seatX + 66 + wag2 * 0.4 + fx * 0.65 - curl * 0.45, y: seatY - 26 + wag1 * 0.7 + huntDrop + fy * 0.60 - curl * 0.55)
        var tip = CGPoint(x: seatX + 91 + wag2 * 0.5 + fx, y: seatY - 30 + wag1 * 0.85 + huntDrop + fy)
        if mirrorTail {
            root.x = 2 * seatX - root.x
            c1.x = 2 * seatX - c1.x
            c2.x = 2 * seatX - c2.x
            tip.x = 2 * seatX - tip.x
        }

        var bestDist: CGFloat = .greatestFiniteMagnitude
        var bestPt = tip
        for t: CGFloat in [0.35, 0.58, 0.80, 1.0] {
            let u = 1 - t
            let pt = CGPoint(
                x: u*u*u*root.x + 3*u*u*t*c1.x + 3*u*t*t*c2.x + t*t*t*tip.x,
                y: u*u*u*root.y + 3*u*u*t*c1.y + 3*u*t*t*c2.y + t*t*t*tip.y
            )
            let d = hypot(pt.x - cp.x, pt.y - cp.y)
            if d < bestDist {
                bestDist = d
                bestPt = pt
            }
        }

        if bestDist < 24.0 {
            var ax = bestPt.x - cp.x
            var ay = bestPt.y - cp.y
            let len = hypot(ax, ay)
            if len < 1.0 {
                ax = 0.35
                ay = -0.94
            } else {
                ax /= len
                ay /= len
            }
            let flickSign: CGFloat = mirrorTail ? -1.0 : 1.0
            let targetX = max(-24.0, min(36.0, (ax * flickSign) * 32.0 + ((ax * flickSign) >= 0 ? 6.0 : -4.0)))
            let targetY = max(-44.0, min(38.0, ay * 40.0 + (ay < 0 ? -8.0 : 6.0)))
            tailFlick.target = CGPoint(x: targetX, y: targetY)
            tailCurl.target = ay >= 0 ? -18.0 : 20.0
            if tailFlickCooldown <= 0 {
                tailFlick.x.velocity += (ax * flickSign) * 240.0
                tailFlick.y.velocity += ay * 280.0
                tailCurl.velocity += (ay >= 0 ? -150.0 : 170.0)
                earTwitch.velocity += 1.4
                tailFlickCooldown = 0.16
            }
            tailFlickHold = 0.30
            tailAgility.target = 1.0
            sleepiness = max(0, sleepiness - 0.15)
            lastLocalInteractTime = CACurrentMediaTime()
        }
    }

    /// Called by the overlay window when cursor strokes across the cat's head or body.
    func registerPetStroke(canvasPoint: CGPoint, delta: CGFloat, isHead: Bool, at timestamp: CFTimeInterval? = nil) {
        guard CatSettings.shared.petInteraction else { return }
        let now = timestamp ?? CACurrentMediaTime()
        lastPetTime = now
        lastLocalInteractTime = now
        petCursorCanvasPos = canvasPoint
        sleepiness = 0

        let energy = min(delta / 26.0, 0.35)
        if isHead {
            let prevHeadIntensity = petHeadIntensity
            petHeadIntensity = min(1.0, petHeadIntensity + energy + 0.08)
            petBodyIntensity = max(petBodyIntensity, petHeadIntensity * 0.6)
            let activeAccessory = (duoRole == .solo && !hasExplicitAssignedAccessory)
                ? CatSettings.shared.accessory
                : assignedAccessory
            if activeAccessory == .hollyBellCollar,
               prevHeadIntensity < 0.55 && petHeadIntensity >= 0.55,
               now - lastBellCollarChimeTime >= 3.0 {
                lastBellCollarChimeTime = now
                KeySoundEngine.shared.playHolidayChime(.bellTap)
            }
        } else {
            petBodyIntensity = min(1.0, petBodyIntensity + energy + 0.07)
        }

        petStrokeAccumulator += delta
        if !isCurrentlyPetting && petStrokeAccumulator > 45 {
            isCurrentlyPetting = true
            CatSettings.shared.totalPetCount += 1
        }

        // Gentle nuzzle toward cursor (OverlayWindow already un-flips canvasPoint into local canvas space)
        let dx = (canvasPoint.x - CatPhysics.seatAnchor.x) / 60.0
        headTilt.target = max(-0.18, min(0.18, dx * 0.16))
        headOffsetY.velocity += 18
    }

    private func spawnFloatingKeycap(label: String, near pt: CGPoint, now: CFTimeInterval) {
        if now - lastBadgeTime < 0.38 {
            badgeCascadeIndex = (badgeCascadeIndex + 1) % 6
        } else {
            badgeCascadeIndex = 0
        }
        lastBadgeTime = now

        // Spread fast bursts gracefully so they stay readable like "F O J F E A"
        let spreadOffsets: [CGFloat] = [-10, 14, -22, 26, 2, 36]
        let dx = spreadOffsets[badgeCascadeIndex] + CGFloat.random(in: -3...3)
        let startX = max(55, min(315, pt.x + dx * 0.45))
        let startY = pt.y - 26 - CGFloat(badgeCascadeIndex % 2) * 8

        let badge = FloatingKeycap(
            id: nextBadgeID,
            label: label,
            position: CGPoint(x: startX, y: startY),
            velocity: CGPoint(x: dx * 0.65, y: -36 - CGFloat.random(in: 0...14)),
            rotation: CGFloat.random(in: -0.07...0.07)
        )
        nextBadgeID += 1
        floatingKeycaps.append(badge)
        if floatingKeycaps.count > 16 {
            floatingKeycaps.removeFirst(floatingKeycaps.count - 16)
        }
    }

    // MARK: - 60 FPS Simulation Step

    func step(
        dt rawDt: CGFloat,
        windowFrameInScreen: CGRect,
        scripted: ScriptedFrameInput? = nil,
        pollGlobalMouse: Bool = true
    ) {
        let dt = min(rawDt, 1.0 / 25.0)
        time += dt

        if duoRole == .solo && !hasExplicitAssignedCoat {
            applySettingsCoat(CatSettings.shared.coatTheme)
        }
        if duoRole == .solo && !hasExplicitAssignedHat {
            applySettingsHat(CatSettings.shared.hat)
        }
        if duoRole == .solo && !hasExplicitAssignedAccessory {
            applySettingsAccessory(CatSettings.shared.accessory)
        }
        if assignedAccessory == .none {
            accessoryJigglePhase = 0
        } else if accessoryJigglePhase > 0 {
            accessoryJigglePhase *= max(0, 1.0 - dt * 9.5)
            if accessoryJigglePhase < 0.006 {
                accessoryJigglePhase = 0
            }
        }

        let engine = InputEngine.shared
        if scripted == nil && pollGlobalMouse {
            engine.pollMouse(dt: dt)
        }

        let now = scripted?.now ?? CACurrentMediaTime()
        let activeKeys = scripted?.activeKeys ?? engine.activeKeys
        let orderedKeys = scripted?.orderedKeys ?? engine.pressedOrder
        let curMouseVel = scripted?.mouseVelocity ?? engine.mouseVelocity
        let curMouseLoc = scripted?.mouseScreenPos ?? engine.lastMouseLocation
        let curLeftMouse = scripted?.leftMouseDown ?? engine.leftMouseDown
        let curRightMouse = scripted?.rightMouseDown ?? engine.rightMouseDown
        let curLastMouseMove = scripted?.lastMouseMoveTime ?? engine.lastMouseMoveTime
        let curLastMouseClick = scripted?.lastMouseClickTime ?? engine.lastMouseClickTime
        let curLastKeyTime = scripted?.lastKeyActivityTime ?? engine.lastKeyActivityTime

        // 1. Solo play timer & prop simulation + graceful petting decay
        if soloPlayTimer > 0 {
            soloPlayElapsed += dt
            soloPlayTimer = max(0, soloPlayTimer - dt)
        }
        let soloProgress: CGFloat = soloPlayTimer > 0.01 ? soloPlayProgress : 0
        let soloEnv: CGFloat = {
            guard soloPlayTimer > 0.01 else { return 0 }
            let fadeIn: CGFloat
            let fadeOutStart: CGFloat
            switch soloPlayKind {
            case .happyWave:
                fadeIn = 0.14
                fadeOutStart = 0.72
            case .bellyUpCute:
                fadeIn = 0.10
                fadeOutStart = (4.2 - 0.45) / 4.2
            case .snackMunch:
                fadeIn = 0.08
                fadeOutStart = 0.86
            default:
                fadeIn = 0.10
                fadeOutStart = 0.86
            }
            if soloProgress < fadeIn {
                let u = soloProgress / fadeIn
                return u * u * (3 - 2 * u)
            } else if soloProgress > fadeOutStart {
                let u = max(0, (1.0 - soloProgress) / (1.0 - fadeOutStart))
                return u * u * (3 - 2 * u)
            }
            return 1.0
        }()

        if giftPounceTimer > 0 {
            giftPounceTimer = max(0, giftPounceTimer - dt)
        }
        let giftPounceProgress: CGFloat = (giftPounceTimer > 0 && giftPounceDuration > 0.01)
            ? max(0, min(1, 1.0 - giftPounceTimer / giftPounceDuration))
            : 0
        let giftPounceEnv: CGFloat = (giftPounceTimer > 0) ? sin(giftPounceProgress * .pi) : 0

        if isSoloPlaying {
            let t = soloPlayElapsed
            switch soloPlayKind {
            case .yarnBall:
                bellyUpBlend = 0
                snackMunchPhase = 0
                snackCheekPuff = 0
                let phase = t * 2.55
                let amp: CGFloat = (soloSideSign == 0) ? 62.0 : 48.0
                let rawBallX = 184.0 + soloSideSign * 16.0 + sin(phase) * amp
                let ballX: CGFloat
                if soloSideSign < 0 {
                    ballX = max(118.0, min(212.0, rawBallX))
                } else if soloSideSign > 0 {
                    ballX = max(156.0, min(250.0, rawBallX))
                } else {
                    ballX = rawBallX
                }
                let hop = abs(sin(phase * 2.0))
                let ballY = 254.0 - hop * 16.0
                let vx = cos(phase) * amp * 2.55
                yarnBallPos = CGPoint(x: ballX, y: ballY)
                yarnBallSpin += (vx / 13.5) * dt
            case .butterflyChase:
                bellyUpBlend = 0
                snackMunchPhase = 0
                snackCheekPuff = 0
                let rawButterflyX = 184.0 + soloSideSign * 16.0 + sin(t * 2.6) * 54.0
                let butterflyX: CGFloat
                if soloSideSign < 0 {
                    butterflyX = max(114.0, min(220.0, rawButterflyX))
                } else if soloSideSign > 0 {
                    butterflyX = max(148.0, min(254.0, rawButterflyX))
                } else {
                    butterflyX = rawButterflyX
                }
                butterflyPos = CGPoint(
                    x: butterflyX,
                    y: 74.0 + sin(t * 5.2) * 14.0
                )
                butterflyWingPhase += dt * 26.0
            case .bigStretch:
                bellyUpBlend = 0
                snackMunchPhase = 0
                snackCheekPuff = 0
                if soloProgress >= 0.65 && !bigStretchSprung {
                    bigStretchSprung = true
                    bodySquash.velocity += 2.4
                    headOffsetY.velocity -= 28
                    earTwitch.velocity += 4.2
                }
            case .snackMunch:
                bellyUpBlend = 0
                snackMunchPhase += dt * 11.0
                let chewPulse = abs(sin(snackMunchPhase))
                let puffEnv: CGFloat
                if t < 0.36 {
                    let u = max(0, min(1, t / 0.36))
                    puffEnv = u * u * (3 - 2 * u)
                } else if soloPlayTimer < 0.48 {
                    let u = max(0, min(1, soloPlayTimer / 0.48))
                    puffEnv = u * u * (3 - 2 * u)
                } else {
                    puffEnv = 1.0
                }
                snackCheekPuff = max(0, min(1, puffEnv * (0.76 + 0.24 * chewPulse)))

                if soloProgress >= 0.78 && !snackMunchSparklesSpawned {
                    snackMunchSparklesSpawned = true
                    earTwitch.velocity += 3.5
                    bodySquash.velocity -= 1.2
                    let headX = CatPhysics.seatAnchor.x + bodyShiftX.value
                    let headY = 86 + headOffsetY.value
                    let offsets: [(dx: CGFloat, dy: CGFloat, vx: CGFloat, vy: CGFloat)] = [
                        (-34, 2, -14, -26),
                        (0, -14, 0, -32),
                        (34, 2, 14, -26)
                    ]
                    for o in offsets {
                        sparkles.append(PurrSparkle(
                            position: CGPoint(x: headX + o.dx + CGFloat.random(in: -3...3), y: headY + o.dy + CGFloat.random(in: -3...3)),
                            velocity: CGPoint(x: o.vx, y: o.vy),
                            isSleepZ: false
                        ))
                    }
                }
            case .bellyUpCute:
                snackMunchPhase = 0
                snackCheekPuff = 0
                if t < 0.42 {
                    let u = max(0, min(1, t / 0.42))
                    bellyUpBlend = u * u * (3 - 2 * u)
                } else if soloPlayTimer < 0.45 {
                    let u = max(0, min(1, soloPlayTimer / 0.45))
                    bellyUpBlend = u * u * (3 - 2 * u)
                } else {
                    bellyUpBlend = 1.0
                }

                bellySparkleCooldown -= dt
                if bellyUpBlend > 0.45 && bellySparkleCooldown <= 0 {
                    bellySparkleCooldown = 0.62
                    let sx = CatPhysics.seatAnchor.x + bodyShiftX.value + CGFloat.random(in: -40...40)
                    let sy = 94 + CGFloat.random(in: -12...14)
                    sparkles.append(PurrSparkle(
                        position: CGPoint(x: sx, y: sy),
                        velocity: CGPoint(x: CGFloat.random(in: -9...9), y: -24),
                        isSleepZ: false
                    ))
                }
            case .noseSnowflake:
                bellyUpBlend = 0
                snackMunchPhase = 0
                snackCheekPuff = 0
                if soloProgress < 0.68 {
                    let u = max(0, min(1, soloProgress / 0.24))
                    crossEyeAmount = u * u * (3 - 2 * u)
                } else {
                    crossEyeAmount = max(0, crossEyeAmount - dt * 12.0)
                    if !noseSnowflakeShook {
                        noseSnowflakeShook = true
                        earTwitch.velocity += 5.2
                        bodySquash.velocity -= 0.9
                        let headX = CatPhysics.seatAnchor.x + bodyShiftX.value
                        let noseY = 124.0 + headOffsetY.value
                        let flakeOffsets: [(dx: CGFloat, dy: CGFloat, vx: CGFloat, vy: CGFloat)] = [
                            (-14, -4, -22, -20),
                            (14, -4, 22, -20),
                            (-10, 6, -18, -10),
                            (10, 6, 18, -10)
                        ]
                        for o in flakeOffsets {
                            sparkles.append(PurrSparkle(
                                position: CGPoint(x: headX + o.dx, y: noseY + o.dy),
                                velocity: CGPoint(x: o.vx, y: o.vy),
                                isSleepZ: false
                            ))
                        }
                    }
                }
            case .giftUnwrap:
                bellyUpBlend = 0
                snackMunchPhase = 0
                snackCheekPuff = 0
                if soloProgress >= 0.48 && !giftPoppedChimePlayed {
                    giftPoppedChimePlayed = true
                    KeySoundEngine.shared.playHolidayChime(.giftUnwrap)
                    earTwitch.velocity += 4.8
                    bodySquash.velocity -= 1.6
                    headOffsetY.velocity -= 18
                    let boxX: CGFloat = (soloSideSign < 0) ? 124.0 : 242.0
                    let boxY: CGFloat = 216.0
                    let sparkOffsets: [(dx: CGFloat, dy: CGFloat, vx: CGFloat, vy: CGFloat)] = [
                        (-16, -6, -18, -32),
                        (0, -14, 0, -38),
                        (16, -6, 18, -32)
                    ]
                    for o in sparkOffsets {
                        sparkles.append(PurrSparkle(
                            position: CGPoint(x: boxX + o.dx, y: boxY + o.dy),
                            velocity: CGPoint(x: o.vx, y: o.vy),
                            isSleepZ: false
                        ))
                    }
                }
            default:
                bellyUpBlend = 0
                snackMunchPhase = 0
                snackCheekPuff = 0
            }
        } else {
            bellyUpBlend = 0
            snackMunchPhase = 0
            snackCheekPuff = 0
        }
        if !isSoloPlaying || soloPlayKind != .noseSnowflake {
            if crossEyeAmount > 0 {
                crossEyeAmount = max(0, crossEyeAmount - dt * 8.0)
            }
        }

        if now - lastPetTime > 0.28 {
            let headDecayRate: CGFloat = (soloPlayTimer > 0.65 && soloPlayKind == .happyWave) ? 0.35 : 1.4
            petHeadIntensity = max(0, petHeadIntensity - dt * headDecayRate)
            petBodyIntensity = max(0, petBodyIntensity - dt * 1.2)
            if petHeadIntensity < 0.05 && petBodyIntensity < 0.05 {
                isCurrentlyPetting = false
                petStrokeAccumulator = 0
            }
        } else if (petHeadIntensity > 0.55 || petBodyIntensity > 0.55) {
            petSparkleCooldown -= dt
            if petSparkleCooldown <= 0 {
                petSparkleCooldown = 0.42
                let sx = CatPhysics.seatAnchor.x + CGFloat.random(in: -44...44)
                let sy = 88 + CGFloat.random(in: -14...18)
                sparkles.append(PurrSparkle(
                    position: CGPoint(x: sx, y: sy),
                    velocity: CGPoint(x: CGFloat.random(in: -10...10), y: -24),
                    isSleepZ: false
                ))
            }
        }
        if isSoloPlaying && (soloPlayKind == .pawLick || soloPlayKind == .snackMunch) && soloEnv > 0.05 {
            petBodyIntensity = max(petBodyIntensity, 0.75 * soloEnv)
        }

        // 2. Sleepy idle detection (+ cute yawn right before drifting off to sleep!)
        let lastAnyActivity = max(curLastKeyTime, max(curLastMouseMove, lastPetTime))
        let globalIdleSeconds: CGFloat = lastAnyActivity > 0 ? CGFloat(max(0, now - lastAnyActivity)) : 0
        let idleSeconds: CGFloat = roleIdleOverrideSeconds ?? globalIdleSeconds
        let hasActiveRoleKeys: Bool = {
            if duoRole == .solo {
                return !activeKeys.isEmpty
            }
            return activeKeys.contains { k in
                if k.visualKey == .space {
                    return duoAssignedSpace
                }
                return duoRole == .left ? k.prefersLeftPaw : !k.prefersLeftPaw
            }
        }()

        // Coat-personality yawn/sleep onset so buddies never yawn or fall asleep on the exact same frame!
        let roleSleepStagger: CGFloat = (duoRole == .right) ? 1.8 : 0.0
        let yawnOnsetSeconds: CGFloat = (isPlushSleepyCoat ? 38.0 : 54.0) + roleSleepStagger
        let sleepOnsetSeconds: CGFloat = (isPlushSleepyCoat ? 42.0 : 58.0) + roleSleepStagger
        let sleepRampDuration: CGFloat = 34.0 // 42s -> 76s for plush; 58s -> 92s for agile

        // Spontaneous autonomous solo-play trigger for ALL coats (45...85s cooldown, gated by mutual exclusion!)
        if !isSoloPlaying && sleepiness < 0.5 && scripted == nil {
            if !allowAutonomousSoloPlay || isDuoInteractionActive {
                if autonomousSoloPlayCooldown < 10.0 {
                    autonomousSoloPlayCooldown = CGFloat.random(in: 12.0...22.0)
                }
            } else {
                autonomousSoloPlayCooldown -= dt
                if autonomousSoloPlayCooldown <= 0
                    && sleepiness < 0.25
                    && idleSeconds > 14.0
                    && !hasActiveRoleKeys
                    && !isScruffDragging
                    && dizzyTimer <= 0 {
                    startAutonomousSoloPlay()
                }
            }
        }
        if !hasActiveRoleKeys && idleSeconds > yawnOnsetSeconds && !isYawning && !hasYawnedThisIdle {
            isYawning = true
            hasYawnedThisIdle = true
            yawnTimer = 0
        }
        if hasActiveRoleKeys || idleSeconds < 5 {
            isYawning = false
            hasYawnedThisIdle = false
            yawnAmount = max(0, yawnAmount - dt * 6.0)
        } else if isYawning {
            yawnTimer += dt
            if yawnTimer < 0.65 {
                let u = yawnTimer / 0.65
                yawnAmount = u * u * (3 - 2 * u)
            } else if yawnTimer < 1.55 {
                yawnAmount = 1.0
            } else if yawnTimer < 2.35 {
                let u = (2.35 - yawnTimer) / 0.80
                yawnAmount = u * u * (3 - 2 * u)
            } else {
                yawnAmount = 0
                isYawning = false
            }
        } else {
            yawnAmount = max(0, yawnAmount - dt * 4.0)
        }
        if isSoloPlaying && soloPlayKind == .bigStretch && soloProgress < 0.65 {
            let stretchYawnU = soloProgress / 0.65
            yawnAmount = max(yawnAmount, sin(stretchYawnU * .pi) * 0.55)
        }
        if !hasActiveRoleKeys && !isScruffDragging && !isSoloPlaying && dizzyTimer <= 0 && idleSeconds > sleepOnsetSeconds {
            let targetSleep = min(1.0, (idleSeconds - sleepOnsetSeconds) / sleepRampDuration)
            sleepiness += (targetSleep - sleepiness) * dt * 1.5
            if targetSleep >= 1.0 && sleepiness > 0.985 {
                sleepiness = 1.0
            }
            if sleepiness >= 0.8 && sleepiness < 0.97 && sleepZsSpawned < 2 {
                sleepZCooldown -= dt
                if sleepZCooldown <= 0 {
                    sleepZCooldown = 2.6
                    sleepZsSpawned += 1
                    sparkles.append(PurrSparkle(
                        position: CGPoint(x: CatPhysics.seatAnchor.x + 42, y: 100),
                        velocity: CGPoint(x: 12, y: -18),
                        isSleepZ: true
                    ))
                }
            }
        } else {
            sleepiness = max(0, sleepiness - dt * 5.0)
            if sleepiness < 0.5 {
                sleepZsSpawned = 0
                sleepZCooldown = 0
            }
        }

        // 2b. Fast Mouse Movement -> Hunting / Stalking Mode (dilated round boba pupils + low crouch!)
        // Sustained > 10s of rapid mouse shaking -> Dizzy spiral eyes & slump beside keyboard!
        let mouseSpeed = hypot(curMouseVel.dx, curMouseVel.dy)
        let allowMouseHunt = (duoRole != .right) || sleepiness < 0.45
        if allowMouseHunt && !isScruffDragging && dizzyTimer <= 0 && mouseSpeed > 1500 && petHeadIntensity < 0.25 && petBodyIntensity < 0.25 {
            // Only rapid mouse shaking/flicking triggers hunting dilation (ignore casual movement)
            let boost = min(1.0, (mouseSpeed - 1500) / 1800.0)
            huntIntensity.target = min(1.0, huntIntensity.target + (0.40 + boost * 1.25) * dt)
            sleepiness = 0
        } else {
            // Calm down quickly once cursor stops darting
            huntIntensity.target = max(0.0, huntIntensity.target - dt * 1.15)
        }
        if duoHuntBoost > 0 {
            huntIntensity.target = max(huntIntensity.target, min(1.0, duoHuntBoost))
        }
        if isSoloPlaying && soloEnv > 0.01 {
            switch soloPlayKind {
            case .yarnBall:
                huntIntensity.target = max(huntIntensity.target, 0.85 * soloEnv)
            case .tailChase:
                huntIntensity.target = max(huntIntensity.target, 0.80 * soloEnv)
            case .butterflyChase:
                huntIntensity.target = max(huntIntensity.target, 0.92 * soloEnv)
            case .bellyUpCute:
                huntIntensity.target = max(huntIntensity.target, 0.72 * soloEnv)
            case .noseSnowflake:
                if soloProgress < 0.68 {
                    huntIntensity.target = max(huntIntensity.target, 0.65 * soloEnv)
                }
            case .ornamentBat:
                huntIntensity.target = max(huntIntensity.target, 0.88 * soloEnv)
            case .giftUnwrap:
                huntIntensity.target = max(huntIntensity.target, (soloProgress >= 0.48 ? 0.92 : 0.52) * soloEnv)
            default:
                break
            }
        }
        huntIntensity.step(dt: dt, stiffness: 85, damping: 16)
        let hunt = max(0, min(1, huntIntensity.value))

        if !isScruffDragging && !isSoloPlaying && dizzyTimer <= 0 && hunt > 0.42 {
            fastMouseDuration += dt
            if fastMouseDuration >= 10.0 {
                dizzyTimer = 6.0
                fastMouseDuration = 0
                huntIntensity.target = 0
                sleepiness = 0
            }
        } else if dizzyTimer <= 0 {
            fastMouseDuration = max(0, fastMouseDuration - dt * 1.5)
        }
        if dizzyTimer > 0 {
            dizzyTimer = max(0, dizzyTimer - dt)
            dizzyIntensity.target = 1.0
            dizzyPhase += dt * 7.5
        } else if fastMouseDuration > 6.8 {
            // Stage 2 (6.8s -> 10.0s): Pre-dizzy warning — stars appear first, then spiral eyes & upright wobble!
            let pre = min(1.0, (fastMouseDuration - 6.8) / 3.2)
            dizzyIntensity.target = pre * 0.48
            dizzyPhase += dt * 7.5
        } else {
            dizzyIntensity.target = 0.0
        }
        dizzyIntensity.step(dt: dt, stiffness: 75, damping: 14)
        let dizzy = max(0, min(1, dizzyIntensity.value))

        // 2c. 2D Scruff-drag inertia + shake-dizzy, idle lie-on-keyboard, episodic anger, and music headphones
        scruffDrag.target = isScruffDragging ? 1.0 : 0.0
        scruffSwing.target = isScruffDragging ? max(-0.36, min(0.36, -scruffDragDx * 0.018)) : 0.0
        scruffSwingY.target = isScruffDragging ? max(-1.0, min(1.0, -scruffDragDy * 0.045)) : 0.0
        scruffTailSwing.target = isScruffDragging ? max(-1.0, min(1.0, -scruffDragDx * 0.032)) : 0.0
        scruffDragDx *= 0.82
        scruffDragDy *= 0.80
        scruffDrag.step(dt: dt, stiffness: 170, damping: 16)
        scruffSwing.step(dt: dt, stiffness: 110, damping: 10)
        scruffSwingY.step(dt: dt, stiffness: 130, damping: 12)
        scruffTailSwing.step(dt: dt, stiffness: 75, damping: 8.5)
        let scruff = max(0, min(1, scruffDrag.value))

        if isScruffDragging {
            let recentlyReversing = scruffReversalCount >= 2 && (now - scruffLastReversalTime) < 0.45
            if recentlyReversing {
                scruffShakeDuration += dt
                if scruffShakeDuration >= 1.1 {
                    scruffDizzyTimer = 2.5
                    scruffShakeDuration = 0
                    scruffReversalCount = 0
                }
            } else if now - scruffLastReversalTime >= 0.45 {
                scruffShakeDuration = max(0, scruffShakeDuration - dt * 1.4)
                scruffReversalCount = 0
            }
        }
        if scruffDizzyTimer > 0 {
            scruffDizzyTimer = max(0, scruffDizzyTimer - dt)
            scruffDizzyIntensity.target = 1.0
            if dizzyTimer <= 0 && fastMouseDuration <= 6.8 {
                dizzyPhase += dt * 7.5
            }
        } else {
            scruffDizzyIntensity.target = 0.0
        }
        scruffDizzyIntensity.step(dt: dt, stiffness: 90, damping: 14)

        lieIntensity.target = (!isScruffDragging && dizzyTimer <= 0 && sleepiness > 0.65)
            ? min(1.0, (sleepiness - 0.65) / 0.30) : 0.0
        lieIntensity.step(dt: dt, stiffness: 55, damping: 14)
        let lie = max(0, min(1, lieIntensity.value))

        // Episodic anger: >= 3.0s sustained kpm >= 260 -> 4.2s burst -> 24...32s cooldown (petHead drains 2.6x faster!)
        if angerCooldown > 0 {
            angerCooldown = max(0, angerCooldown - dt)
        }
        let kpm = CGFloat(engine.currentKPM)
        let roleTypingActive = (duoRole == .solo) || hasActiveRoleKeys || idleSeconds < 1.5
        let canBuildAnger = roleTypingActive && !isScruffDragging && dizzyTimer <= 0 && scruffDizzyTimer <= 0 && sleepiness < 0.3
        if angerEpisodeTimer > 0 {
            if isScruffDragging || dizzyTimer > 0 || scruffDizzyTimer > 0 {
                angerEpisodeTimer = 0
                angerCooldown = CGFloat.random(in: 24.0...32.0)
            } else {
                let drainRate: CGFloat = petHeadIntensity > 0.2 ? 2.6 : 1.0
                angerEpisodeTimer = max(0, angerEpisodeTimer - dt * drainRate)
                if angerEpisodeTimer <= 0 {
                    angerCooldown = CGFloat.random(in: 24.0...32.0)
                }
            }
            highKpmSustainedDuration = 0
        } else if canBuildAnger && angerCooldown <= 0 && kpm >= 260 {
            highKpmSustainedDuration += dt
            if highKpmSustainedDuration >= 3.0 {
                angerEpisodeTimer = 4.2
                highKpmSustainedDuration = 0
            }
        } else {
            highKpmSustainedDuration = max(0, highKpmSustainedDuration - dt * 1.5)
        }
        let baseAnger: CGFloat = angerEpisodeTimer > 0 ? min(1.0, angerEpisodeTimer / 0.6) : 0.0
        angerIntensity.target = min(1.0, max(baseAnger, duoAngerBoost))
        angerIntensity.step(dt: dt, stiffness: 70, damping: 14)
        let anger = max(0, min(1, angerIntensity.value))

        // Music headphones & beat vibe
        let wantsHeadphones = CatSettings.shared.musicHeadphones
            && MusicDetector.shared.isPlayingMusic
            && sleepiness < 0.55
            && !isScruffDragging
            && dizzyIntensity.value < 0.3
        musicHeadphoneIntensity.target = wantsHeadphones ? 1.0 : 0.0
        musicHeadphoneIntensity.step(dt: dt, stiffness: 110, damping: 16)
        let musicVibe = max(0, min(1, musicHeadphoneIntensity.value))
        if musicVibe > 0.05 {
            musicBeatPhase += dt * 4.6
            musicNoteCooldown -= dt
            if musicNoteCooldown <= 0 {
                musicNoteCooldown = CGFloat.random(in: 1.25...1.6)
                let sideSign: CGFloat = Bool.random() ? 1.0 : -1.0
                let nx = CatPhysics.seatAnchor.x + bodyShiftX.value + sideSign * CGFloat.random(in: 24...44)
                let ny = 82 + headOffsetY.value + CGFloat.random(in: -10...6)
                musicNotes.append(MusicNoteParticle(
                    position: CGPoint(x: nx, y: ny),
                    velocity: CGPoint(x: sideSign * CGFloat.random(in: 8...18), y: -CGFloat.random(in: 20...30)),
                    age: 0,
                    isDoubleNote: Bool.random()
                ))
                if musicNotes.count > 4 {
                    musicNotes.removeFirst(musicNotes.count - 4)
                }
            }
        } else {
            musicNoteCooldown = min(musicNoteCooldown, 0.5)
        }

        // 3. Determine limb targets (Left Paw, Right Paw, 3rd-Key Hind Foot!)
        let tapHoldWindow: CFTimeInterval = 0.14
        let allowMouse = (duoRole != .right)
        let curMiddleMouse = mousePressMiddle.target > 0.5
        let mouseRecent = allowMouse && ((now - curLastMouseMove < 2.2) || curLeftMouse || curRightMouse || curMiddleMouse)
        let mouseActivelyUsed = allowMouse && ((now - curLastMouseMove < 0.75) || curLeftMouse || curRightMouse || curMiddleMouse)

        var leftKey: PhysicalKey? = nil
        var rightKey: PhysicalKey? = nil
        var footKey: PhysicalKey? = nil
        let roleKeys: [PhysicalKey]

        if duoRole == .solo {
            roleKeys = orderedKeys
            // Partition active keys
            var leftCandidates: [PhysicalKey] = []
            var rightCandidates: [PhysicalKey] = []
            for k in orderedKeys {
                if k.prefersLeftPaw { leftCandidates.append(k) }
                else { rightCandidates.append(k) }
            }

            leftKey = leftCandidates.last
            rightKey = rightCandidates.last

            // If 2+ keys are pressed on the same side, let the free paw help —
            // UNLESS viewer-left paw (cat's right hand) is actively driving the mouse!
            if leftKey == nil && rightCandidates.count >= 2 && !mouseActivelyUsed {
                let sorted = rightCandidates.sorted {
                    KeyboardLayout.canvasPoint(for: $0).x < KeyboardLayout.canvasPoint(for: $1).x
                }
                leftKey = sorted.first
                rightKey = sorted.last
            } else if rightKey == nil && leftCandidates.count >= 2 {
                let sorted = leftCandidates.sorted {
                    KeyboardLayout.canvasPoint(for: $0).x < KeyboardLayout.canvasPoint(for: $1).x
                }
                leftKey = sorted.first
                rightKey = sorted.last
            }

            // 3+ simultaneous keys (or 2+ keys while other hand is busy on the mouse!) -> HIND FOOT EASTER EGG!!
            if CatSettings.shared.footEasterEgg {
                if orderedKeys.count >= 3 {
                    footKey = orderedKeys.first { $0 != leftKey && $0 != rightKey }
                } else if mouseActivelyUsed && leftKey == nil && rightCandidates.count >= 2 {
                    footKey = rightCandidates.first { $0 != rightKey }
                }
            }
        } else {
            // Duo mode: Left Buddy handles prefersLeftPaw (and assigned .space) + mouse;
            // Right Buddy handles !prefersLeftPaw (and assigned .space), NEVER grabs mouse.
            roleKeys = orderedKeys.filter { k in
                if k.visualKey == .space {
                    return duoAssignedSpace
                }
                return duoRole == .left ? k.prefersLeftPaw : !k.prefersLeftPaw
            }

            if roleKeys.count == 1, let only = roleKeys.first {
                let pt = localKeyboardPoint(for: only)
                if pt.x < CatPhysics.seatAnchor.x && !mouseActivelyUsed {
                    leftKey = only
                } else {
                    rightKey = only
                }
            } else if roleKeys.count >= 2 {
                let sorted = roleKeys.sorted {
                    localKeyboardPoint(for: $0).x < localKeyboardPoint(for: $1).x
                }
                if mouseActivelyUsed {
                    rightKey = sorted.last
                } else {
                    leftKey = sorted.first
                    rightKey = sorted.last
                }
            }

            if CatSettings.shared.footEasterEgg {
                if roleKeys.count >= 3 {
                    footKey = roleKeys.first { $0 != leftKey && $0 != rightKey }
                } else if mouseActivelyUsed && leftKey == nil && roleKeys.count >= 2 {
                    footKey = roleKeys.first { $0 != rightKey }
                }
            }
        }

        // Keep quick taps visible for a tiny snappy window
        if leftKey == nil, let rec = recentLeftKey, now - rec.time < tapHoldWindow {
            leftKey = rec.key
        }
        if rightKey == nil, let rec = recentRightKey, now - rec.time < tapHoldWindow {
            rightKey = rec.key
        }

        // Pointer movement: smooth 2.5D Magic Trackpad finger-glide or subtle mini-mouse velocity sway
        let usesTrackpad = CatSettings.shared.effectiveUsesTrackpad
        isTrackpadActive = usesTrackpad
        let pointerBaseCenter = usesTrackpad ? CatPhysics.trackpadBaseCenter : CatPhysics.mouseBaseCenter
        let pointerEngaged = mouseRecent && sleepiness < 0.3 && !duoSuppressPointerRest
        if allowMouse {
            let mouseFlipSign: CGFloat = CatSettings.shared.flipHorizontal ? -1.0 : 1.0
            if usesTrackpad {
                if pointerEngaged {
                    let sFrame = Self.screenFrame(containing: curMouseLoc, now: now)
                    let nx = max(0, min(1, (curMouseLoc.x - sFrame.minX) / max(1, sFrame.width)))
                    let mappedNx = CatSettings.shared.flipHorizontal ? (1.0 - nx) : nx
                    let fromTop = max(0, min(1, 1.0 - (curMouseLoc.y - sFrame.minY) / max(1, sFrame.height)))
                    let velU = max(-0.08, min(0.08, -curMouseVel.dx * mouseFlipSign * 0.00018))
                    let velV = max(-0.08, min(0.08, curMouseVel.dy * 0.00022))
                    let u = max(0.18, min(0.82, (0.78 - mappedNx * 0.56) + velU))
                    let v = max(0.18, min(0.82, (0.78 - fromTop * 0.56) + velV))
                    let touchPt = CatPhysics.trackpadQuadPoint(u: u, v: v)
                    var targetDx = touchPt.x - CatPhysics.trackpadBaseCenter.x
                    let targetDy = touchPt.y - CatPhysics.trackpadBaseCenter.y
                    if duoRole == .left {
                        let anchorX = CatPhysics.seatAnchor.x + duoBodyShiftOffset
                        let baseLocalX = CatPhysics.trackpadBaseCenter.x + localKeyOffsetX
                        targetDx = max((anchorX - 96.0) - baseLocalX, min((anchorX - 30.0) - baseLocalX, targetDx))
                    }
                    mouseOffset.target = CGPoint(x: targetDx, y: targetDy)
                    mouseOffset.step(dt: dt, stiffness: 210, damping: 23)
                } else {
                    mouseOffset.target = .zero
                    mouseOffset.step(dt: dt, stiffness: 150, damping: 20)
                }
                trackpadNib.target = CGPoint(
                    x: CatPhysics.trackpadBaseCenter.x + mouseOffset.target.x,
                    y: CatPhysics.trackpadBaseCenter.y + mouseOffset.target.y
                )
                trackpadNib.step(dt: dt, stiffness: 210, damping: 23)
            } else {
                let targetMouseDx = max(-5.5, min(5.5, curMouseVel.dx * mouseFlipSign * 0.0045))
                let targetMouseDy = max(-4.5, min(4.5, -curMouseVel.dy * 0.0045))
                mouseOffset.target = CGPoint(x: targetMouseDx, y: targetMouseDy)
                mouseOffset.step(dt: dt, stiffness: 120, damping: 16)
                trackpadNib.target = CatPhysics.trackpadBaseCenter
                trackpadNib.step(dt: dt, stiffness: 150, damping: 20)
            }
            mousePressLeft.step(dt: dt, stiffness: 400, damping: 24)
            mousePressRight.step(dt: dt, stiffness: 400, damping: 24)
            mousePressMiddle.step(dt: dt, stiffness: 400, damping: 24)
        } else {
            mouseOffset.target = .zero
            mousePressLeft.target = 0
            mousePressRight.target = 0
            mousePressMiddle.target = 0
            trackpadNib.target = CatPhysics.trackpadBaseCenter
            mouseOffset.step(dt: dt, stiffness: 120, damping: 16)
            trackpadNib.step(dt: dt, stiffness: 150, damping: 20)
            mousePressLeft.step(dt: dt, stiffness: 400, damping: 24)
            mousePressRight.step(dt: dt, stiffness: 400, damping: 24)
            mousePressMiddle.step(dt: dt, stiffness: 400, damping: 24)
        }

        let liveMouseCenter = CGPoint(
            x: pointerBaseCenter.x + localKeyOffsetX + mouseOffset.point.x,
            y: pointerBaseCenter.y + mouseOffset.point.y
        )

        let soloWaveL = sin(soloProgress * .pi * 5.0)
        let soloWaveR = sin(soloProgress * .pi * 5.0 + 0.75)
        let soloSeatX = CatPhysics.seatAnchor.x + bodyShiftX.value

        // Left paw target (dangles limply during scruff pickup / duo interaction override / sprawls when dizzy / solo play / tucks when lying)
        if scruff > 0.35 {
            leftPaw.target = CGPoint(x: CatPhysics.seatAnchor.x - 16 + scruffSwing.value * 26, y: CatPhysics.seatAnchor.y + 12 + scruffSwingY.value * 5.0)
            leftPawTyping = true
            leftPawOnMouse = false
        } else if let overrideLeft = duoPawOverride.left {
            leftPaw.target = overrideLeft
            leftPawTyping = true
            leftPawOnMouse = false
        } else if dizzy > 0.35 {
            // Relaxed paws staying natural inside the toppled cat frame
            leftPaw.target = CatPhysics.leftPawRest
            leftPawTyping = false
            leftPawOnMouse = false
        } else if let lk = leftKey {
            leftPaw.target = typingPawTarget(for: lk, rest: CatPhysics.leftPawRest)
            leftPawTyping = true
            leftPawOnMouse = false
        } else if giftPounceEnv > 0.01 && !giftPounceGlanceOnly && (giftPounceUnwrapped || !giftPounceUseRightPaw) {
            leftPawOnMouse = false
            if giftPounceUnwrapped {
                leftPaw.target = CGPoint(
                    x: CatPhysics.leftPawRest.x - 10.0 * giftPounceEnv,
                    y: CatPhysics.leftPawRest.y - 32.0 * giftPounceEnv
                )
            } else {
                let reach = sin(min(1.0, giftPounceProgress / 0.65) * .pi)
                let bapDip = exp(-pow((giftPounceProgress - 0.36) / 0.14, 2.0)) * 14.0
                leftPaw.target = CGPoint(
                    x: CatPhysics.leftPawRest.x + (giftPounceLocalTarget.x - CatPhysics.leftPawRest.x) * reach,
                    y: CatPhysics.leftPawRest.y + (giftPounceLocalTarget.y - CatPhysics.leftPawRest.y) * reach + bapDip
                )
            }
            leftPawTyping = true
        } else if soloEnv > 0.01 {
            leftPawOnMouse = false
            switch soloPlayKind {
            case .yarnBall:
                let leftReach = max(0, min(1, (194.0 - yarnBallPos.x) / 62.0)) * soloEnv
                if leftReach > 0.14 {
                    let batY = yarnBallPos.y - 6.0 - abs(sin(soloPlayElapsed * 8.0)) * 7.0
                    leftPaw.target = CGPoint(
                        x: CatPhysics.leftPawRest.x + (yarnBallPos.x + 8.0 - CatPhysics.leftPawRest.x) * leftReach,
                        y: CatPhysics.leftPawRest.y + (batY - CatPhysics.leftPawRest.y) * leftReach
                    )
                    leftPawTyping = true
                } else {
                    leftPaw.target = CGPoint(
                        x: CatPhysics.leftPawRest.x - 4.0 * soloEnv,
                        y: CatPhysics.leftPawRest.y - 10.0 * soloEnv
                    )
                    leftPawTyping = false
                }
            case .pawLick:
                leftPaw.target = CatPhysics.leftPawRest
                leftPawTyping = false
            case .bigStretch:
                if soloProgress < 0.65 {
                    let u = min(1.0, soloProgress / 0.25)
                    let ease = u * u * (3 - 2 * u)
                    leftPaw.target = CGPoint(
                        x: CatPhysics.leftPawRest.x - 12.0 * ease,
                        y: CatPhysics.leftPawRest.y + (266.0 - CatPhysics.leftPawRest.y) * ease
                    )
                    leftPawTyping = true
                } else {
                    leftPaw.target = CatPhysics.leftPawRest
                    leftPawTyping = false
                }
            case .tailChase:
                leftPaw.target = CGPoint(
                    x: CatPhysics.leftPawRest.x + 8.0 * soloEnv,
                    y: CatPhysics.leftPawRest.y - 4.0 * soloEnv
                )
                leftPawTyping = false
            case .butterflyChase:
                let leftBias = max(0.0, min(1.0, (198.0 - butterflyPos.x) / 72.0))
                let leftUp = (0.30 + 0.70 * leftBias) * soloEnv
                let batY = 178.0 - 16.0 * abs(sin(soloPlayElapsed * 7.2))
                let targetX = CatPhysics.seatAnchor.x - 24.0 + (butterflyPos.x - CatPhysics.seatAnchor.x) * 0.35
                leftPaw.target = CGPoint(
                    x: CatPhysics.leftPawRest.x + (targetX - CatPhysics.leftPawRest.x) * leftUp,
                    y: CatPhysics.leftPawRest.y + (batY - CatPhysics.leftPawRest.y) * leftUp
                )
                leftPawTyping = true
            case .happyWave:
                leftPaw.target = CGPoint(
                    x: CatPhysics.leftPawRest.x - (10.0 + soloWaveL * 6.0) * soloEnv,
                    y: CatPhysics.leftPawRest.y - (38.0 + abs(soloWaveL) * 14.0) * soloEnv
                )
                leftPawTyping = true
            case .snackMunch:
                leftPaw.target = CGPoint(
                    x: CatPhysics.leftPawRest.x + 5.0 * soloEnv,
                    y: CatPhysics.leftPawRest.y - (12.0 + abs(sin(snackMunchPhase * 0.5)) * 3.5) * soloEnv
                )
                leftPawTyping = true
            case .bellyUpCute:
                leftPaw.target = CGPoint(
                    x: CatPhysics.leftPawRest.x - 6.0 * soloEnv,
                    y: CatPhysics.leftPawRest.y - (42.0 + sin(time * 6.5) * 8.0) * soloEnv
                )
                leftPawTyping = true
            case .noseSnowflake:
                leftPaw.target = CatPhysics.leftPawRest
                leftPawTyping = false
            case .ornamentBat:
                if soloSideSign < 0 {
                    let batPhase = soloPlayElapsed * 4.4
                    let swat = max(0, sin(batPhase))
                    let damping = max(0.25, 1.0 - soloProgress * 0.35)
                    let swingX = sin(batPhase) * 34.0 * damping
                    let targetX = 184.0 + soloSideSign * 16.0 + swingX * 0.45 - 8.0
                    let targetY = 170.0 - swat * 24.0
                    leftPaw.target = CGPoint(
                        x: CatPhysics.leftPawRest.x + (targetX - CatPhysics.leftPawRest.x) * soloEnv,
                        y: CatPhysics.leftPawRest.y + (targetY - CatPhysics.leftPawRest.y) * soloEnv
                    )
                    leftPawTyping = true
                } else {
                    leftPaw.target = CatPhysics.leftPawRest
                    leftPawTyping = false
                }
            case .giftUnwrap:
                if soloSideSign < 0 {
                    if soloProgress < 0.48 {
                        let reach = min(1.0, soloProgress / 0.12) * soloEnv
                        let bap1 = exp(-pow((soloProgress - 0.24) / 0.060, 2.0))
                        let bap2 = exp(-pow((soloProgress - 0.46) / 0.055, 2.0))
                        let bap = max(bap1, bap2)
                        let targetX: CGFloat = 132.0
                        let targetY: CGFloat = 212.0 + bap * 18.0
                        leftPaw.target = CGPoint(
                            x: CatPhysics.leftPawRest.x + (targetX - CatPhysics.leftPawRest.x) * reach,
                            y: CatPhysics.leftPawRest.y + (targetY - CatPhysics.leftPawRest.y) * reach
                        )
                        leftPawTyping = true
                    } else {
                        let popRecoil = max(0, 1.0 - (soloProgress - 0.48) / 0.24) * soloEnv
                        leftPaw.target = CGPoint(
                            x: CatPhysics.leftPawRest.x - 10.0 * popRecoil,
                            y: CatPhysics.leftPawRest.y - 26.0 * popRecoil
                        )
                        leftPawTyping = popRecoil > 0.15
                    }
                } else {
                    leftPaw.target = CatPhysics.leftPawRest
                    leftPawTyping = false
                }
            }
        } else if pointerEngaged {
            if usesTrackpad {
                let pressDip = max(mousePressLeft.value, max(mousePressRight.value, mousePressMiddle.value)) * 1.4
                leftPaw.target = CGPoint(x: liveMouseCenter.x + 1.5, y: liveMouseCenter.y - 1.5 + pressDip)
            } else {
                leftPaw.target = CGPoint(x: liveMouseCenter.x + 2, y: liveMouseCenter.y - 3)
            }
            leftPawTyping = false
            leftPawOnMouse = true
        } else {
            // Keep paws tucked neatly in rest position when curling into a sleeping cat ball!
            leftPaw.target = CatPhysics.leftPawRest
            leftPawTyping = false
            leftPawOnMouse = false
        }

        // Right paw target
        if scruff > 0.35 {
            rightPaw.target = CGPoint(x: CatPhysics.seatAnchor.x + 16 + scruffSwing.value * 26, y: CatPhysics.seatAnchor.y + 12 + scruffSwingY.value * 5.0)
            rightPawTyping = true
        } else if let overrideRight = duoPawOverride.right {
            rightPaw.target = overrideRight
            rightPawTyping = true
        } else if dizzy > 0.35 {
            rightPaw.target = CatPhysics.rightPawRest
            rightPawTyping = false
        } else if let rk = rightKey {
            rightPaw.target = typingPawTarget(for: rk, rest: CatPhysics.rightPawRest)
            rightPawTyping = true
        } else if giftPounceEnv > 0.01 && !giftPounceGlanceOnly && (giftPounceUnwrapped || giftPounceUseRightPaw) {
            if giftPounceUnwrapped {
                rightPaw.target = CGPoint(
                    x: CatPhysics.rightPawRest.x + 10.0 * giftPounceEnv,
                    y: CatPhysics.rightPawRest.y - 32.0 * giftPounceEnv
                )
            } else {
                let reach = sin(min(1.0, giftPounceProgress / 0.65) * .pi)
                let bapDip = exp(-pow((giftPounceProgress - 0.36) / 0.14, 2.0)) * 14.0
                rightPaw.target = CGPoint(
                    x: CatPhysics.rightPawRest.x + (giftPounceLocalTarget.x - CatPhysics.rightPawRest.x) * reach,
                    y: CatPhysics.rightPawRest.y + (giftPounceLocalTarget.y - CatPhysics.rightPawRest.y) * reach + bapDip
                )
            }
            rightPawTyping = true
        } else if soloEnv > 0.01 {
            switch soloPlayKind {
            case .yarnBall:
                let rightReach = max(0, min(1, (yarnBallPos.x - 174.0) / 62.0)) * soloEnv
                if rightReach > 0.14 {
                    let batY = yarnBallPos.y - 6.0 - abs(cos(soloPlayElapsed * 8.0)) * 7.0
                    rightPaw.target = CGPoint(
                        x: CatPhysics.rightPawRest.x + (yarnBallPos.x - 8.0 - CatPhysics.rightPawRest.x) * rightReach,
                        y: CatPhysics.rightPawRest.y + (batY - CatPhysics.rightPawRest.y) * rightReach
                    )
                    rightPawTyping = true
                } else {
                    rightPaw.target = CGPoint(
                        x: CatPhysics.rightPawRest.x + 4.0 * soloEnv,
                        y: CatPhysics.rightPawRest.y - 10.0 * soloEnv
                    )
                    rightPawTyping = false
                }
            case .pawLick:
                let lickX = soloSeatX + 18.0
                let lickY = 152.0 + sin(soloPlayElapsed * 9.0) * 5.0
                rightPaw.target = CGPoint(
                    x: CatPhysics.rightPawRest.x + (lickX - CatPhysics.rightPawRest.x) * soloEnv,
                    y: CatPhysics.rightPawRest.y + (lickY - CatPhysics.rightPawRest.y) * soloEnv
                )
                rightPawTyping = true
            case .bigStretch:
                if soloProgress < 0.65 {
                    let u = min(1.0, soloProgress / 0.25)
                    let ease = u * u * (3 - 2 * u)
                    rightPaw.target = CGPoint(
                        x: CatPhysics.rightPawRest.x + 12.0 * ease,
                        y: CatPhysics.rightPawRest.y + (266.0 - CatPhysics.rightPawRest.y) * ease
                    )
                    rightPawTyping = true
                } else {
                    rightPaw.target = CatPhysics.rightPawRest
                    rightPawTyping = false
                }
            case .tailChase:
                let batX = soloSeatX + 46.0 + sin(soloPlayElapsed * 9.5) * 7.0
                let batY = 204.0 + cos(soloPlayElapsed * 9.5) * 8.0
                rightPaw.target = CGPoint(
                    x: CatPhysics.rightPawRest.x + (batX - CatPhysics.rightPawRest.x) * soloEnv,
                    y: CatPhysics.rightPawRest.y + (batY - CatPhysics.rightPawRest.y) * soloEnv
                )
                rightPawTyping = true
            case .butterflyChase:
                let rightBias = max(0.0, min(1.0, (butterflyPos.x - 170.0) / 72.0))
                let rightUp = (0.30 + 0.70 * rightBias) * soloEnv
                let batY = 178.0 - 16.0 * abs(cos(soloPlayElapsed * 7.2))
                let targetX = CatPhysics.seatAnchor.x + 24.0 + (butterflyPos.x - CatPhysics.seatAnchor.x) * 0.35
                rightPaw.target = CGPoint(
                    x: CatPhysics.rightPawRest.x + (targetX - CatPhysics.rightPawRest.x) * rightUp,
                    y: CatPhysics.rightPawRest.y + (batY - CatPhysics.rightPawRest.y) * rightUp
                )
                rightPawTyping = true
            case .happyWave:
                rightPaw.target = CGPoint(
                    x: CatPhysics.rightPawRest.x + (10.0 + soloWaveR * 6.0) * soloEnv,
                    y: CatPhysics.rightPawRest.y - (38.0 + abs(soloWaveR) * 14.0) * soloEnv
                )
                rightPawTyping = true
            case .snackMunch:
                // 3–4 eager scoops from desk (x: 205, y: 236) up to mouth (x: 184, y: 158)
                let u = max(0, min(1, (soloProgress - 0.02) / 0.87))
                let rawCycle = u * 3.0
                let f = rawCycle - floor(rawCycle)
                let lift: CGFloat
                if f < 0.20 {
                    let s = f / 0.20
                    lift = s * s * (3 - 2 * s)
                } else if f < 0.80 {
                    lift = 1.0
                } else {
                    let s = (1.0 - f) / 0.20
                    lift = s * s * (3 - 2 * s)
                }
                let deskX = (soloSideSign < 0) ? (soloSeatX - 28.0) : (soloSeatX + 21.0)
                let deskY: CGFloat = 236.0
                let mouthX = soloSeatX + sin(snackMunchPhase * 0.5) * 2.2
                let mouthY: CGFloat = 158.0 + sin(snackMunchPhase) * 3.2
                let scoopArcX = sin(lift * .pi) * ((soloSideSign < 0) ? -5.5 : 5.5)
                let targetX = deskX + (mouthX - deskX) * lift + scoopArcX
                let targetY = deskY + (mouthY - deskY) * lift
                rightPaw.target = CGPoint(
                    x: CatPhysics.rightPawRest.x + (targetX - CatPhysics.rightPawRest.x) * soloEnv,
                    y: CatPhysics.rightPawRest.y + (targetY - CatPhysics.rightPawRest.y) * soloEnv
                )
                rightPawTyping = true
            case .bellyUpCute:
                rightPaw.target = CGPoint(
                    x: CatPhysics.rightPawRest.x + 6.0 * soloEnv,
                    y: CatPhysics.rightPawRest.y - (42.0 - sin(time * 6.5) * 8.0) * soloEnv
                )
                rightPawTyping = true
            case .noseSnowflake:
                rightPaw.target = CatPhysics.rightPawRest
                rightPawTyping = false
            case .ornamentBat:
                if soloSideSign >= 0 {
                    let batPhase = soloPlayElapsed * 4.4
                    let swat = max(0, sin(batPhase))
                    let damping = max(0.25, 1.0 - soloProgress * 0.35)
                    let swingX = sin(batPhase) * 34.0 * damping
                    let targetX = 184.0 + soloSideSign * 16.0 + swingX * 0.45 + 8.0
                    let targetY = 170.0 - swat * 24.0
                    rightPaw.target = CGPoint(
                        x: CatPhysics.rightPawRest.x + (targetX - CatPhysics.rightPawRest.x) * soloEnv,
                        y: CatPhysics.rightPawRest.y + (targetY - CatPhysics.rightPawRest.y) * soloEnv
                    )
                    rightPawTyping = true
                } else {
                    rightPaw.target = CatPhysics.rightPawRest
                    rightPawTyping = false
                }
            case .giftUnwrap:
                if soloSideSign >= 0 {
                    if soloProgress < 0.48 {
                        let reach = min(1.0, soloProgress / 0.12) * soloEnv
                        let bap1 = exp(-pow((soloProgress - 0.24) / 0.060, 2.0))
                        let bap2 = exp(-pow((soloProgress - 0.46) / 0.055, 2.0))
                        let bap = max(bap1, bap2)
                        let targetX: CGFloat = 234.0
                        let targetY: CGFloat = 212.0 + bap * 18.0
                        rightPaw.target = CGPoint(
                            x: CatPhysics.rightPawRest.x + (targetX - CatPhysics.rightPawRest.x) * reach,
                            y: CatPhysics.rightPawRest.y + (targetY - CatPhysics.rightPawRest.y) * reach
                        )
                        rightPawTyping = true
                    } else {
                        let popRecoil = max(0, 1.0 - (soloProgress - 0.48) / 0.24) * soloEnv
                        rightPaw.target = CGPoint(
                            x: CatPhysics.rightPawRest.x + 10.0 * popRecoil,
                            y: CatPhysics.rightPawRest.y - 26.0 * popRecoil
                        )
                        rightPawTyping = popRecoil > 0.15
                    }
                } else {
                    rightPaw.target = CatPhysics.rightPawRest
                    rightPawTyping = false
                }
            }
        } else {
            rightPaw.target = CatPhysics.rightPawRest
            rightPawTyping = false
        }

        // Hind foot target (3rd simultaneous key!)
        if let fk = footKey {
            hindFoot.target = localKeyboardPoint(for: fk)
            hindFootActive.target = 1.0
        } else {
            hindFoot.target = CatPhysics.hindFootRest
            hindFootActive.target = 0.0
        }

        // Held physical keys determine the mode; repeats and mouse buttons do not count.
        let tailKeyCount = (duoRole == .solo) ? activeKeys.count : roleKeys.count
        tailTyping.target = (CatSettings.shared.tailEasterEgg && tailKeyCount == 4) ? 1 : 0
        tailTyping.step(dt: dt, stiffness: 180, damping: 24)
        // Marquee chase across the keyboard deck: steady sweep, faster while many keys are held.
        if isMarqueeAnimating {
            marqueeBoost.target = max(0, min(1, (CGFloat(activeKeys.count) - 2) / 5))
            marqueeBoost.step(dt: dt, stiffness: 90, damping: 20)
            marqueePhase = (marqueePhase + dt * (0.42 + 0.40 * marqueeBoost.value)).truncatingRemainder(dividingBy: 1.0)
        }
        let tailKey = roleKeys.first { $0 != leftKey && $0 != rightKey && $0 != footKey }
        var tip = tailTyping.target > 0 ? tailKey.map { localKeyboardPoint(for: $0) } ?? CGPoint(x: 275, y: 196) : CGPoint(x: 275, y: 196)
        tip.y -= tailTyping.target * (1 + sin(time * 18)) * 3
        tailTip.target = tip
        tailTip.step(dt: dt, stiffness: 280, damping: 26)

        tailFlickHold = max(0, tailFlickHold - dt)
        tailFlickCooldown = max(0, tailFlickCooldown - dt)
        if tailFlickHold <= 0 {
            tailFlick.target = .zero
            tailCurl.target = 0
            tailAgility.target = 0
        }
        if isSoloPlaying && soloEnv > 0.01 {
            if soloPlayKind == .bigStretch && soloProgress < 0.65 {
                let u = min(1.0, soloProgress / 0.25)
                let ease = u * u * (3 - 2 * u)
                tailCurl.target = 26.0 * ease
            } else if soloPlayKind == .tailChase {
                tailFlick.target = CGPoint(
                    x: sin(soloPlayElapsed * 8.5) * 26.0 * soloEnv,
                    y: cos(soloPlayElapsed * 6.5) * 28.0 * soloEnv
                )
                tailCurl.target = sin(soloPlayElapsed * 7.0) * 24.0 * soloEnv
                tailAgility.target = max(tailAgility.target, 0.9 * soloEnv)
            } else if soloPlayKind == .bellyUpCute {
                tailFlick.target = CGPoint(
                    x: sin(time * 6.8) * 18.0 * soloEnv,
                    y: cos(time * 6.8) * 10.0 * soloEnv
                )
                tailCurl.target = 14.0 * soloEnv
                tailAgility.target = max(tailAgility.target, 0.85 * soloEnv)
            } else if soloPlayKind == .snackMunch {
                tailCurl.target = 10.0 * soloEnv
                tailAgility.target = max(tailAgility.target, 0.55 * soloEnv)
            }
        }
        tailFlick.step(dt: dt, stiffness: 150, damping: 12)
        tailCurl.step(dt: dt, stiffness: 135, damping: 10.5)
        tailAgility.step(dt: dt, stiffness: 40, damping: 10)

        leftPaw.step(dt: dt, stiffness: 360, damping: 24)
        rightPaw.step(dt: dt, stiffness: 360, damping: 24)
        hindFoot.step(dt: dt, stiffness: 320, damping: 22)
        hindFootActive.step(dt: dt, stiffness: 260, damping: 22)

        // 4. Expressive body lean, squash, head & ears
        var targetShiftX: CGFloat = 0
        var targetBodyTilt: CGFloat = 0
        if leftPawOnMouse && !rightPawTyping {
            if usesTrackpad || duoRole != .solo {
                let reach = leftPaw.point.x - CatPhysics.leftPawRest.x
                targetShiftX = max(-11.5, min(-2.5, reach * 0.12))
                targetBodyTilt = max(-0.088, min(-0.02, reach * 0.0009))
            } else {
                targetShiftX = -10
                targetBodyTilt = -0.075
            }
        } else if leftPawOnMouse && rightPawTyping {
            targetShiftX = -3
            targetBodyTilt = (rightPaw.point.x - 196) * 0.0008
        } else if leftPawTyping || rightPawTyping {
            let avgX = ((leftPawTyping ? leftPaw.point.x : 184) + (rightPawTyping ? rightPaw.point.x : 184)) * 0.5
            targetShiftX = (avgX - 184) * 0.14
            targetBodyTilt = (avgX - 184) * 0.0011
        }
        let dizzyOutwardRaw = max(0, min(1, (dizzy - 0.35) / 0.65))
        let dizzyOutwardEase = dizzyOutwardRaw * dizzyOutwardRaw * (3 - 2 * dizzyOutwardRaw)
        let dizzyOutwardShift: CGFloat = (soloSideSign != 0) ? (soloSideSign * 24.0 * dizzyOutwardEase) : 0
        let dizzyOutwardTilt: CGFloat = (soloSideSign != 0) ? (soloSideSign * 0.12 * dizzy) : 0
        bodyShiftX.target = max(-16, min(16, targetShiftX)) + duoBodyShiftOffset + dizzyOutwardShift
        bodyTilt.target = max(-0.12, min(0.12, targetBodyTilt)) + scruffSwing.value * scruff + dizzyOutwardTilt
        // Keep body sleek & natural during lie/dizzy (zero fat distortion; renderer handles smooth rigid fall & forward sprawl!)
        let crouchHunt = (isSoloPlaying && soloPlayKind == .bellyUpCute) ? 0 : hunt
        var targetBodySquash: CGFloat = 1.0 - crouchHunt * 0.11 + scruff * 0.16
        if isSoloPlaying && soloPlayKind == .bigStretch && soloProgress < 0.65 {
            let u = min(1.0, soloProgress / 0.25)
            let ease = u * u * (3 - 2 * u)
            targetBodySquash = 1.0 - 0.24 * ease
        }
        bodySquash.target = targetBodySquash

        let musicNodY = musicVibe > 0.05 ? sin(musicBeatPhase * 2.0) * 2.2 * musicVibe : 0
        var soloHeadY: CGFloat = 0
        if soloEnv > 0.01 {
            switch soloPlayKind {
            case .happyWave:
                soloHeadY = -abs(sin(soloProgress * .pi * 4.0)) * 5.5 * soloEnv
            case .bigStretch:
                if soloProgress < 0.65 {
                    let u = min(1.0, soloProgress / 0.25)
                    let ease = u * u * (3 - 2 * u)
                    soloHeadY = 10.0 * ease
                }
            case .butterflyChase:
                soloHeadY = -6.0 * soloEnv
            case .yarnBall:
                soloHeadY = 3.5 * soloEnv
            case .pawLick:
                soloHeadY = 2.5 * soloEnv
            case .tailChase:
                soloHeadY = 2.0 * soloEnv
            case .snackMunch:
                soloHeadY = (2.5 + sin(snackMunchPhase) * 1.8) * soloEnv
            case .bellyUpCute:
                soloHeadY = 4.0 * soloEnv
            case .noseSnowflake:
                soloHeadY = (soloProgress < 0.68 ? -2.2 : 0.8) * soloEnv
            case .ornamentBat:
                soloHeadY = (-3.5 - max(0, sin(soloPlayElapsed * 4.4)) * 2.5) * soloEnv
            case .giftUnwrap:
                soloHeadY = (soloProgress < 0.48 ? 3.5 : -3.2) * soloEnv
            }
        }
        if isSoloPlaying && soloPlayKind == .bigStretch && soloProgress < 0.65 {
            headOffsetY.target = soloHeadY - scruff * 10.0 + musicNodY
        } else {
            headOffsetY.target = ((leftPawTyping || rightPawTyping) ? 3.5 : (sleepiness * 5.0 + hunt * 10.5))
                - scruff * 10.0 + musicNodY + soloHeadY
        }
        earFold.target = max(petHeadIntensity * 0.7, petBodyIntensity * 0.45) + sleepiness * 0.25 - hunt * 0.18
            + scruff * 0.35 + anger * 0.45 + dizzy * 0.35 + duoEarFoldBoost
        earTwitch.target = 0

        bodyShiftX.step(dt: dt, stiffness: 140, damping: 18)
        bodyTilt.step(dt: dt, stiffness: 140, damping: 18)
        bodySquash.step(dt: dt, stiffness: 280, damping: 18)
        headOffsetY.step(dt: dt, stiffness: 180, damping: 19)
        earFold.step(dt: dt, stiffness: 120, damping: 16)
        earTwitch.step(dt: dt, stiffness: 320, damping: 16)

        // 5. 2.5D Head Turning (Yaw + Pitch) + Eye Tracking!
        // Head smoothly turns in pseudo-3D toward the mouse cursor (or subtly nods down toward keys while typing).
        let effectiveLastKeyTime = (duoRole == .solo) ? curLastKeyTime : lastOwnKeyTime
        let typingRecently = hasActiveRoleKeys || (effectiveLastKeyTime > 0 && (now - effectiveLastKeyTime < 0.65))
        let mouseMovedRecently = (now - curLastMouseMove < 1.2)
        let eyeOriginCanvas = CGPoint(x: CatPhysics.seatAnchor.x + bodyShiftX.value, y: 124 + headOffsetY.value)

        // Compute normalized vector from cat head to real macOS screen cursor
        let activeCanvasWidth = (duoRole == .solo) ? CatPhysics.soloCanvasSize.width : CatPhysics.duoCanvasSize.width
        let scale = max(0.2, windowFrameInScreen.width / activeCanvasWidth)
        let isFlipped = CatSettings.shared.flipHorizontal
        let rawCanvasHeadX = eyeOriginCanvas.x + worldOffsetX
        let displayedCanvasHeadX = isFlipped ? (activeCanvasWidth - rawCanvasHeadX) : rawCanvasHeadX
        let headScreenX = windowFrameInScreen.minX + displayedCanvasHeadX * scale
        let headScreenY = windowFrameInScreen.maxY - eyeOriginCanvas.y * scale
        let cursor = curMouseLoc
        let rawCurDx = (cursor.x - headScreenX) / 290.0
        let curDx = isFlipped ? -rawCurDx : rawCurDx
        let curDy = -(cursor.y - headScreenY) / 260.0
        let curMag = hypot(curDx, curDy)
        let clampedCur = min(1.0, curMag)
        let cursorNX = curMag > 0.001 ? (curDx / curMag) * clampedCur : 0
        let cursorNY = curMag > 0.001 ? (curDy / curMag) * clampedCur : 0

        let lookTargetX: CGFloat
        let lookTargetY: CGFloat
        if typingRecently && !mouseMovedRecently, let keyPt = lastTypedPoint {
            let kdx = max(-0.85, min(0.85, (keyPt.x - eyeOriginCanvas.x) / 95.0))
            let kdy = max(-0.3, min(0.92, (keyPt.y - eyeOriginCanvas.y) / 125.0))
            lookTargetX = kdx
            lookTargetY = kdy
        } else if typingRecently && mouseMovedRecently, let keyPt = lastTypedPoint {
            // Blend mouse & typing naturally when gaming with mouse + keyboard!
            let kdx = max(-0.85, min(0.85, (keyPt.x - eyeOriginCanvas.x) / 95.0))
            lookTargetX = cursorNX * 0.72 + kdx * 0.28
            lookTargetY = cursorNY * 0.72 + 0.25
        } else {
            lookTargetX = cursorNX
            lookTargetY = cursorNY
        }

        // Head turns smoothly in 2.5D (yaw & pitch) — locks on faster during hunting mode!
        let musicPitchNod = musicVibe > 0.05 ? sin(musicBeatPhase * 2.0) * 0.08 * musicVibe : 0
        var soloEyeGazeOverride: CGPoint? = nil
        var soloTiltOverride: CGFloat? = nil
        if let yawOverride = duoHeadYawOverride {
            headYaw.target = max(-1.0, min(1.0, yawOverride))
            headPitch.target = max(-1.0, min(1.0, duoHeadPitchOverride ?? 0.05))
        } else if giftPounceEnv > 0.01 && !isScruffDragging {
            let gdx = max(-0.92, min(0.92, (giftPounceLocalTarget.x - eyeOriginCanvas.x) / 96.0))
            let gdy: CGFloat = giftPounceUnwrapped
                ? (0.12 - 0.32 * giftPounceEnv)
                : max(-0.1, min(0.75, (giftPounceLocalTarget.y - eyeOriginCanvas.y) / 140.0))
            headYaw.target = gdx * giftPounceEnv
            headPitch.target = gdy * giftPounceEnv
            soloTiltOverride = (giftPounceUnwrapped ? -gdx * 0.16 : gdx * 0.14) * giftPounceEnv
            soloEyeGazeOverride = CGPoint(x: gdx * 0.95 * giftPounceEnv, y: gdy * 0.92 * giftPounceEnv)
        } else if soloEnv > 0.01 && soloPlayKind != .happyWave {
            switch soloPlayKind {
            case .yarnBall:
                let ydx = max(-0.95, min(0.95, (yarnBallPos.x - eyeOriginCanvas.x) / 72.0))
                let ydy = max(-0.2, min(0.95, (yarnBallPos.y - eyeOriginCanvas.y) / 120.0))
                headYaw.target = ydx * soloEnv
                headPitch.target = ydy * soloEnv
                soloEyeGazeOverride = CGPoint(x: ydx * 0.95 * soloEnv, y: ydy * 0.92 * soloEnv)
            case .pawLick:
                headYaw.target = 0.25 * soloEnv
                headPitch.target = 0.24 * soloEnv
                soloTiltOverride = 0.16 * soloEnv
                soloEyeGazeOverride = CGPoint(x: 0.28 * soloEnv, y: 0.34 * soloEnv)
            case .bigStretch:
                headYaw.target = 0
                headPitch.target = (soloProgress < 0.65 ? -0.10 : 0.0) * soloEnv
                soloTiltOverride = sin(soloProgress * .pi * 2.0) * 0.06 * soloEnv
            case .tailChase:
                headYaw.target = 0.92 * soloEnv
                headPitch.target = 0.22 * soloEnv
                soloTiltOverride = 0.14 * soloEnv
                soloEyeGazeOverride = CGPoint(x: 0.95 * soloEnv, y: 0.28 * soloEnv)
            case .butterflyChase:
                let bdx = max(-0.95, min(0.95, (butterflyPos.x - eyeOriginCanvas.x) / 62.0))
                headYaw.target = bdx * soloEnv
                headPitch.target = -0.78 * soloEnv
                soloTiltOverride = bdx * 0.18 * soloEnv
                soloEyeGazeOverride = CGPoint(x: bdx * 0.95 * soloEnv, y: -0.82 * soloEnv)
            case .snackMunch:
                headYaw.target = 0.08 * soloEnv
                headPitch.target = (0.18 + sin(snackMunchPhase) * 0.09) * soloEnv
                soloTiltOverride = sin(soloPlayElapsed * 4.8) * 0.07 * soloEnv
                soloEyeGazeOverride = CGPoint(x: 0.08 * soloEnv, y: 0.22 * soloEnv)
            case .bellyUpCute:
                headYaw.target = sin(soloPlayElapsed * 2.4) * 0.14 * soloEnv
                headPitch.target = -0.08 * soloEnv
                soloTiltOverride = sin(soloPlayElapsed * 2.8) * 0.14 * soloEnv
                soloEyeGazeOverride = CGPoint(x: sin(soloPlayElapsed * 2.4) * 0.16 * soloEnv, y: -0.05 * soloEnv)
            case .noseSnowflake:
                if soloProgress < 0.68 {
                    headYaw.target = 0
                    headPitch.target = -0.22 * soloEnv
                    soloTiltOverride = 0.08 * sin(soloProgress * .pi * 1.5) * soloEnv
                    soloEyeGazeOverride = CGPoint(x: 0, y: 0.24 * crossEyeAmount)
                } else if soloProgress <= 0.95 {
                    let shakeU = (soloProgress - 0.68) / 0.27
                    let damp = max(0, 1.0 - shakeU * 0.65)
                    let wiggle = sin(shakeU * .pi * 6.0) * damp
                    headYaw.target = wiggle * 0.34
                    headPitch.target = -0.05 * (1.0 - shakeU)
                    soloTiltOverride = wiggle * 0.26
                    soloEyeGazeOverride = .zero
                } else {
                    headYaw.target = 0
                    headPitch.target = 0
                    soloTiltOverride = 0
                    soloEyeGazeOverride = .zero
                }
            case .ornamentBat:
                let sideBias: CGFloat = (soloSideSign < 0) ? -0.45 : 0.45
                let damping = max(0.25, 1.0 - soloProgress * 0.35)
                let trackSwing = sin(soloPlayElapsed * 4.4) * 0.24 * damping
                headYaw.target = max(-0.95, min(0.95, (sideBias + trackSwing) * soloEnv))
                headPitch.target = -0.34 * soloEnv
                soloTiltOverride = (sideBias * 0.28 + trackSwing * 0.35) * soloEnv
                soloEyeGazeOverride = CGPoint(
                    x: max(-0.95, min(0.95, (sideBias + trackSwing * 1.35) * soloEnv)),
                    y: -0.48 * soloEnv
                )
            case .giftUnwrap:
                let boxDir: CGFloat = (soloSideSign < 0) ? -1.0 : 1.0
                if soloProgress < 0.48 {
                    headYaw.target = boxDir * 0.62 * soloEnv
                    headPitch.target = 0.42 * soloEnv
                    soloTiltOverride = boxDir * 0.14 * soloEnv
                    soloEyeGazeOverride = CGPoint(x: boxDir * 0.72 * soloEnv, y: 0.48 * soloEnv)
                } else {
                    let prizeRise = min(1.0, (soloProgress - 0.48) / 0.30)
                    headYaw.target = boxDir * 0.56 * soloEnv
                    headPitch.target = (0.26 - 0.52 * prizeRise) * soloEnv
                    soloTiltOverride = -boxDir * 0.14 * prizeRise * soloEnv
                    soloEyeGazeOverride = CGPoint(
                        x: boxDir * 0.64 * soloEnv,
                        y: (0.22 - 0.58 * prizeRise) * soloEnv
                    )
                }
            case .happyWave:
                break
            }
        } else if sleepiness > 0.45 {
            headYaw.target = 0
            headPitch.target = 0.45 * sleepiness
        } else {
            headYaw.target = max(-1.0, min(1.0, lookTargetX))
            headPitch.target = max(-1.0, min(1.0, lookTargetY + musicPitchNod))
        }

        // Sky Shooting Star / Sleigh 2.5D gaze bias when festive interactions are active
        var skyGazeOverride: CGPoint? = nil
        if CatSettings.shared.effectiveChristmasActive,
           CatSettings.shared.christmasInteractions,
           !typingRecently,
           !isScruffDragging,
           sleepiness < 0.45,
           !isSoloPlaying,
           duoHeadYawOverride == nil,
           let skyPt = ChristmasStageController.shared.activeSkyTargetInCanvas {
            let localSkyX = skyPt.x - worldOffsetX
            let sdx = max(-0.92, min(0.92, (localSkyX - eyeOriginCanvas.x) / 115.0))
            let sdy = max(-0.85, min(-0.22, (skyPt.y - eyeOriginCanvas.y) / 95.0))
            let blend: CGFloat = mouseMovedRecently ? 0.55 : 0.85
            headYaw.target = max(-1.0, min(1.0, headYaw.target * (1.0 - blend) + sdx * blend))
            headPitch.target = max(-1.0, min(1.0, headPitch.target * (1.0 - blend) + sdy * blend))
            skyGazeOverride = CGPoint(
                x: max(-1.0, min(1.0, (lookTargetX * 0.88) * (1.0 - blend) + (sdx * 0.95) * blend)),
                y: max(-1.0, min(1.0, (lookTargetY * 0.85) * (1.0 - blend) + (sdy * 0.95) * blend))
            )
        }
        let headStiff: CGFloat = 88 + hunt * 75
        let headDamp: CGFloat = 14.5 + hunt * 4.5
        headYaw.step(dt: dt, stiffness: headStiff, damping: headDamp)
        headPitch.step(dt: dt, stiffness: headStiff, damping: headDamp)

        // Subtle natural head roll coupled to head turning (curious tilt / locked-on hunt / music sway / solo play!)
        let musicSway = musicVibe > 0.05 ? sin(musicBeatPhase) * 0.065 * musicVibe : 0
        let soloTilt = (soloEnv > 0.01 && soloPlayKind == .happyWave) ? sin(soloProgress * .pi * 4.0) * 0.16 * soloEnv : 0
        if let tiltOverride = duoHeadTiltOverride {
            headTilt.target = tiltOverride
        } else if let soloTiltTarget = soloTiltOverride {
            headTilt.target = soloTiltTarget
        } else if now - lastPetTime > 0.28 {
            headTilt.target = bodyTilt.target * 0.45 + headYaw.value * (0.11 + hunt * 0.05) - headYaw.value * headPitch.value * 0.04 + lie * 0.12 + musicSway + soloTilt
        }
        headTilt.step(dt: dt, stiffness: 130, damping: 16)

        // Eyes lead slightly ahead of the 2.5D head turn
        if let yawOverride = duoHeadYawOverride {
            let pitchOverride = duoHeadPitchOverride ?? 0.05
            eyeGaze.target = CGPoint(
                x: max(-1.0, min(1.0, yawOverride * 0.92)),
                y: max(-1.0, min(1.0, pitchOverride * 0.92))
            )
        } else if let soloEyeTarget = soloEyeGazeOverride {
            eyeGaze.target = soloEyeTarget
        } else if let skyEyeTarget = skyGazeOverride {
            eyeGaze.target = skyEyeTarget
        } else {
            eyeGaze.target = CGPoint(x: lookTargetX * 0.88, y: lookTargetY * 0.85)
        }
        eyeGaze.step(dt: dt, stiffness: 210 + hunt * 80, damping: 21)

        // Pupil dilation
        if giftPounceTimer > 0.01 {
            pupilScale.target = giftPounceUnwrapped ? 1.28 : 1.22
        } else if hindFootActive.value > 0.3 {
            pupilScale.target = 1.24
        } else if isSoloPlaying && soloPlayKind == .noseSnowflake && soloProgress < 0.68 {
            pupilScale.target = 1.18
        } else if isSoloPlaying && soloPlayKind == .ornamentBat {
            pupilScale.target = 1.20
        } else if isSoloPlaying && soloPlayKind == .giftUnwrap && soloProgress >= 0.48 {
            pupilScale.target = 1.22
        } else if now - curLastKeyTime > 0.45 && now - curLastMouseClick > 0.45 {
            pupilScale.target = 1.0
        }
        pupilScale.step(dt: dt, stiffness: 150, damping: 18)

        // 6. Blinking (cats lock eyes without blinking during hunting mode!)
        if isBlinking {
            blinkTimer += dt
            let blinkDuration: CGFloat = 0.14
            if blinkTimer >= blinkDuration {
                isBlinking = false
                blinkProgress = 0
                nextBlinkTime = time + CGFloat.random(in: 2.6...5.6)
            } else {
                let p = blinkTimer / blinkDuration
                blinkProgress = sin(p * .pi)
            }
        } else if time >= nextBlinkTime && sleepiness < 0.5 && petHeadIntensity < 0.3 && hunt < 0.35 {
            isBlinking = true
            blinkTimer = 0
        }

        // 7. Tail wag speed reacts organically to energy / petting / hunting tension!
        if sleepiness < 0.98 {
            let kpmBoost = (duoRole != .solo && !hasActiveRoleKeys && idleSeconds > 3.0)
                ? 0
                : min(2.4, CGFloat(engine.currentKPM) / 160.0)
            let petBoost = max(petHeadIntensity, petBodyIntensity) * 1.4
            let huntBoost = hunt * 2.8
            let agilityBoost = max(0, min(1, tailAgility.value)) * 3.2
            let angerBoost = anger * 3.5
            let soloBoost = soloEnv * 2.6
            let calmFactor = (!hasActiveRoleKeys && idleSeconds > 4.0)
                ? max(0.28, 1.0 - CGFloat(min(1.0, (idleSeconds - 4.0) / 8.0)) * 0.72)
                : 1.0
            let baseTailSpeed = max(0, (1.85 - sleepiness * 1.1) * calmFactor)
            let tailSpeed: CGFloat = baseTailSpeed + kpmBoost + petBoost + huntBoost + agilityBoost + angerBoost + soloBoost
            tailPhase += dt * tailSpeed
        }

        // 8. Update per-keycap glows
        if !activeKeys.isEmpty || !keyGlow.isEmpty {
            let visualActive = Set(activeKeys.map { $0.visualKey })
            for (k, v) in keyGlow {
                if visualActive.contains(k) {
                    keyGlow[k] = 1.0
                } else {
                    let next = v - dt * 4.5
                    if next <= 0.01 { keyGlow.removeValue(forKey: k) }
                    else { keyGlow[k] = next }
                }
            }
            for vk in visualActive {
                keyGlow[vk] = 1.0
            }
        }

        // 9. Update floating keycaps
        for i in floatingKeycaps.indices.reversed() {
            floatingKeycaps[i].age += dt
            floatingKeycaps[i].position.x += floatingKeycaps[i].velocity.x * dt
            floatingKeycaps[i].position.y += floatingKeycaps[i].velocity.y * dt
            floatingKeycaps[i].velocity.x *= (1.0 - dt * 2.4)
            floatingKeycaps[i].velocity.y *= (1.0 - dt * 1.6)
            if floatingKeycaps[i].age >= floatingKeycaps[i].lifetime {
                floatingKeycaps.remove(at: i)
            }
        }

        // 10. Update purr / sleep / music note particles
        for i in sparkles.indices.reversed() {
            sparkles[i].age += dt
            sparkles[i].position.x += sparkles[i].velocity.x * dt
            sparkles[i].position.y += sparkles[i].velocity.y * dt
            if sparkles[i].age >= sparkles[i].lifetime {
                sparkles.remove(at: i)
            }
        }
        for i in musicNotes.indices.reversed() {
            musicNotes[i].age += dt
            musicNotes[i].position.x += musicNotes[i].velocity.x * dt + sin(musicNotes[i].age * 4.5) * 6.0 * dt
            musicNotes[i].position.y += musicNotes[i].velocity.y * dt
            if musicNotes[i].age >= musicNotes[i].lifetime {
                musicNotes.remove(at: i)
            }
        }
    }
}
