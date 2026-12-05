import Foundation
import CoreGraphics
import CoreText
import AppKit

enum CatHitZone {
    case none
    case head
    case body
    case permissionPill
    case christmasGift
}

enum CatRenderer {
    private static let sharedRGBSpace = CGColorSpaceCreateDeviceRGB()
    private static let sharedGraySpace = CGColorSpaceCreateDeviceGray()

    private struct RGBA {
        var r: CGFloat
        var g: CGFloat
        var b: CGFloat
        var a: CGFloat

        init(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) {
            self.r = r
            self.g = g
            self.b = b
            self.a = a
        }

        static let white = RGBA(1, 1, 1, 1)

        static func hex(_ hex: Int, _ alpha: CGFloat = 1.0) -> RGBA {
            RGBA(
                CGFloat((hex >> 16) & 255) / 255.0,
                CGFloat((hex >> 8) & 255) / 255.0,
                CGFloat(hex & 255) / 255.0,
                alpha
            )
        }

        func withAlpha(_ newAlpha: CGFloat) -> RGBA {
            RGBA(r, g, b, newAlpha)
        }

        func blended(with other: RGBA, t: CGFloat) -> RGBA {
            let c = max(0, min(1, t))
            return RGBA(
                r + (other.r - r) * c,
                g + (other.g - g) * c,
                b + (other.b - b) * c,
                a + (other.a - a) * c
            )
        }

        var cgColor: CGColor {
            var comps: [CGFloat] = [r, g, b, a]
            return CGColor(colorSpace: CatRenderer.sharedRGBSpace, components: &comps)!
        }

        func setFill(in ctx: CGContext) {
            ctx.setFillColor(red: r, green: g, blue: b, alpha: a)
        }

        func setStroke(in ctx: CGContext) {
            ctx.setStrokeColor(red: r, green: g, blue: b, alpha: a)
        }
    }

    private static func patterned(_ coat: CatCoatTheme) -> Bool {
        coat == .shorthair || coat == .orangeWhite || coat == .silverShaded || coat == .silverWuhua || coat == .tabbyMittens || coat == .tabbyNaonao || coat == .exoticMimi || coat == .chinchillaYige || coat == .munchkinDobby || coat == .goldenDatou || coat == .ragdollTagore
    }
    private static func isCustomHomeCat(_ coat: CatCoatTheme) -> Bool {
        coat == .silverWuhua || coat == .silverShaded || coat == .tabbyMittens || coat == .tabbyNaonao || coat == .exoticMimi || coat == .chinchillaYige || coat == .munchkinDobby || coat == .goldenDatou || coat == .ragdollTagore
    }
    private static func bodyRGBA(_ coat: CatCoatTheme) -> RGBA {
        switch coat {
        case .silverWuhua:    return .hex(0xEBECED)
        case .silverShaded:   return .hex(0xC6CBD1)
        case .tabbyMittens:   return .hex(0x585147)
        case .tabbyNaonao:    return .hex(0x6F6554)
        case .exoticMimi:     return .hex(0x8B6441)
        case .shorthair:      return .hex(0xC2C5C1)
        case .orangeWhite:    return .hex(0xF2EEE4)
        case .chinchillaYige: return .hex(0xD6DCE2)
        case .munchkinDobby:  return .hex(0xB8B5AE)
        case .goldenDatou:    return .hex(0xDFB07A)
        case .ragdollTagore:  return .hex(0xC8B9A6)
        default:              return catBlackRGBA
        }
    }
    private static func limbRGBA(_ coat: CatCoatTheme) -> RGBA {
        switch coat {
        case .silverWuhua:    return .hex(0xF3F2EE)
        case .silverShaded:   return .hex(0xD8DCE0)
        case .tabbyMittens:   return .hex(0x4E473E)
        case .tabbyNaonao:    return .hex(0x6B6150)
        case .exoticMimi:     return .hex(0x865F3D)
        case .orangeWhite:    return .hex(0xD8AA73)
        case .chinchillaYige: return .hex(0xE8ECF0)
        case .munchkinDobby:  return .hex(0xACA69D)
        case .goldenDatou:    return .hex(0xE7BF8E)
        case .ragdollTagore:  return .hex(0x2B1E18)
        default:              return bodyRGBA(coat)
        }
    }
    private static func pawRGBA(_ coat: CatCoatTheme) -> RGBA {
        switch coat {
        case .silverWuhua:    return .hex(0xFBFBF8)
        case .silverShaded:   return .hex(0xF6F6F3)
        case .tabbyMittens:   return .hex(0xF8F7F3)
        case .tabbyNaonao:    return .hex(0xFAF9F5)
        case .exoticMimi:     return .hex(0xA8825C)
        case .shorthair, .orangeWhite: return .hex(0xF2EEE4)
        case .chinchillaYige: return .hex(0xF2F5F8)
        case .munchkinDobby:  return .hex(0xF7F6F2)
        case .goldenDatou:    return .hex(0xDFC199)
        case .ragdollTagore:  return .hex(0xFAF9F6)
        case .siamese:        return siamesePointRGBA
        case .classicBlack:   return catBlackRGBA
        }
    }
    private static func earTailRGBA(_ coat: CatCoatTheme) -> RGBA {
        switch coat {
        case .silverWuhua:    return .hex(0xD6D8DC)
        case .silverShaded:   return .hex(0xBFC0C3)
        case .tabbyMittens:   return .hex(0x453F37)
        case .tabbyNaonao:    return .hex(0x5B5243)
        case .exoticMimi:     return .hex(0x6D4B2F)
        case .chinchillaYige: return .hex(0xD7DCE3)
        case .munchkinDobby:  return .hex(0x969088)
        case .goldenDatou:    return .hex(0xD9A76E)
        case .ragdollTagore:  return .hex(0x231A16)
        case .siamese:        return siamesePointRGBA
        default:              return limbRGBA(coat)
        }
    }
    private static func creaseRGBA(_ coat: CatCoatTheme) -> RGBA {
        switch coat {
        case .silverWuhua:    return .hex(0x9BA0A8, 0.50)
        case .silverShaded:   return .hex(0x858B94, 0.56)
        case .tabbyMittens:   return .hex(0x23211E, 0.68)
        case .tabbyNaonao:    return .hex(0x2D241B, 0.64)
        case .exoticMimi:     return .hex(0x2B231D, 0.64)
        case .chinchillaYige: return .hex(0x9099A6, 0.52)
        case .munchkinDobby:  return .hex(0x45423E, 0.62)
        case .goldenDatou:    return .hex(0x8D7050, 0.54)
        case .ragdollTagore:  return .hex(0x463326, 0.62)
        case .shorthair, .orangeWhite: return .hex(0x8B8171, 0.60)
        default:              return contourMintRGBA
        }
    }

    private static func eyePrimaryRGBA(_ theme: EyeColorTheme) -> RGBA {
        switch theme {
        case .wuhuaEmerald:    return RGBA(0.35, 0.56, 0.48, 1.0)
        case .emeraldSilver:   return RGBA(0.60, 0.63, 0.53, 1.0)
        case .oliveMeadow:     return RGBA(0.70, 0.80, 0.39, 1.0)
        case .naonaoJadeGreen: return .hex(0xA6CC7E)
        case .mimiCopperAmber: return .hex(0xC87422)
        case .neonChartreuse:  return RGBA(0.79, 0.95, 0.25, 1.0)
        case .siameseBlue:     return RGBA(0.69, 0.855, 0.95, 1.0)
        case .warmAmber:       return RGBA(0.98, 0.76, 0.22, 1.0)
        case .iceCyan:         return RGBA(0.45, 0.92, 0.96, 1.0)
        case .referenceHazel:  return RGBA(218.0 / 255.0, 178.0 / 255.0, 87.0 / 255.0, 1.0)
        case .yigeEmerald:     return .hex(0x5FA387)
        case .dobbySeafoam:    return .hex(0x6FA193)
        case .datouLakeGreen:  return .hex(0x5E8F80)
        case .tagoreOceanBlue: return .hex(0x3572A6)
        }
    }

    private static func eyeGlowRGBA(_ theme: EyeColorTheme) -> RGBA {
        switch theme {
        case .wuhuaEmerald:    return RGBA(0.42, 0.66, 0.56, 0.85)
        case .emeraldSilver:   return RGBA(0.62, 0.66, 0.55, 0.85)
        case .oliveMeadow:     return RGBA(0.72, 0.84, 0.38, 0.85)
        case .naonaoJadeGreen: return .hex(0xB8DC8E, 0.85)
        case .mimiCopperAmber: return .hex(0xD4822A, 0.85)
        case .neonChartreuse:  return RGBA(0.77, 0.95, 0.24, 0.85)
        case .siameseBlue:     return RGBA(0.68, 0.85, 0.95, 0.80)
        case .warmAmber:       return RGBA(0.98, 0.74, 0.20, 0.85)
        case .iceCyan:         return RGBA(0.42, 0.90, 0.98, 0.85)
        case .referenceHazel:  return RGBA(218.0 / 255.0, 178.0 / 255.0, 87.0 / 255.0, 0.85)
        case .yigeEmerald:     return .hex(0x8FD1B5, 0.85)
        case .dobbySeafoam:    return .hex(0x9EC8BA, 0.85)
        case .datouLakeGreen:  return .hex(0x8BBAA9, 0.85)
        case .tagoreOceanBlue: return .hex(0x63A4D4, 0.85)
        }
    }

    static let catBlack = NSColor(calibratedRed: 0.085, green: 0.085, blue: 0.095, alpha: 1.0)
    private static let blackOutlineWidth: CGFloat = 1.6
    static let contourMint = NSColor(calibratedRed: 0.82, green: 0.92, blue: 0.89, alpha: 0.76)
    static let whiskerColor = NSColor(calibratedRed: 0.88, green: 0.90, blue: 0.92, alpha: 0.72)

    // Siamese Seal-Point Palette (小豆泥风暖奶白躯干 + 柔和丝绒焦糖可可重点色)
    static let siameseCream    = NSColor(calibratedRed: 0.965, green: 0.937, blue: 0.894, alpha: 1.0) // #F6EFE4
    static let siameseLatte    = NSColor(calibratedRed: 0.918, green: 0.859, blue: 0.784, alpha: 1.0) // #EADBC8
    static let siameseMocha    = NSColor(calibratedRed: 0.416, green: 0.314, blue: 0.255, alpha: 1.0) // #6A5041
    static let siamesePoint    = NSColor(calibratedRed: 0.208, green: 0.149, blue: 0.122, alpha: 1.0) // #35261F
    static let siameseInnerEar = NSColor(calibratedRed: 0.365, green: 0.275, blue: 0.228, alpha: 1.0) // #5D463A
    static let siameseOutline  = NSColor(calibratedRed: 0.68,  green: 0.59,  blue: 0.50,  alpha: 0.42) // soft plush rim
    static let siameseCrease   = NSColor(calibratedRed: 0.553, green: 0.471, blue: 0.404, alpha: 0.54) // #8D7867
    static let siameseWhisker  = NSColor(calibratedRed: 0.478, green: 0.388, blue: 0.325, alpha: 0.62) // #7A6353

    private static let catBlackRGBA        = RGBA(0.085, 0.085, 0.095, 1.0)
    private static let blackOutlineRGBA    = RGBA(1.0, 1.0, 1.0, 0.94)
    private static let contourMintRGBA     = RGBA(0.82, 0.92, 0.89, 0.76)
    private static let whiskerRGBA         = RGBA(0.88, 0.90, 0.92, 0.72)
    private static let siameseCreamRGBA    = RGBA(0.965, 0.937, 0.894, 1.0)
    private static let siameseLatteRGBA    = RGBA(0.918, 0.859, 0.784, 1.0)
    private static let siameseMochaRGBA    = RGBA(0.416, 0.314, 0.255, 1.0)
    private static let siamesePointRGBA    = RGBA(0.208, 0.149, 0.122, 1.0)
    private static let siameseInnerEarRGBA = RGBA(0.365, 0.275, 0.228, 1.0)
    private static let siameseOutlineRGBA  = RGBA(0.68,  0.59,  0.50,  0.42)
    private static let siameseCreaseRGBA   = RGBA(0.553, 0.471, 0.404, 0.54)
    private static let siameseWhiskerRGBA  = RGBA(0.478, 0.388, 0.325, 0.62)

    // Pre-allocated Siamese CGGradients (zero per-frame gradient or colorspace allocations!)
    private static let siameseBodyGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [siameseCreamRGBA.cgColor, siameseLatteRGBA.cgColor] as CFArray,
        locations: [0.15, 1.0]
    )
    private static let siameseMaskGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            siamesePointRGBA.cgColor,
            siamesePointRGBA.withAlpha(0.92).cgColor,
            siameseMochaRGBA.withAlpha(0.62).cgColor,
            siameseMochaRGBA.withAlpha(0.0).cgColor
        ] as CFArray,
        locations: [0.0, 0.42, 0.74, 1.0]
    )
    private static let siameseMuzzleGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            siamesePointRGBA.cgColor,
            siamesePointRGBA.withAlpha(0.85).cgColor,
            siamesePointRGBA.withAlpha(0.0).cgColor
        ] as CFArray,
        locations: [0.0, 0.50, 1.0]
    )
    private static let siameseIrisGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA(0.56, 0.77, 0.90, 1.0).cgColor,
            RGBA(0.71, 0.87, 0.96, 1.0).cgColor,
            RGBA(0.86, 0.945, 0.99, 1.0).cgColor
        ] as CFArray,
        locations: [0.0, 0.55, 1.0]
    )
    private static let siameseLegGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            siameseCreamRGBA.withAlpha(0.0).cgColor,
            siameseMochaRGBA.withAlpha(0.75).cgColor,
            siamesePointRGBA.cgColor
        ] as CFArray,
        locations: [0.05, 0.50, 0.82]
    )
    private static let siameseLimbGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            siameseCreamRGBA.withAlpha(0.0).cgColor,
            siameseCreamRGBA.cgColor,
            siameseMochaRGBA.cgColor,
            siamesePointRGBA.cgColor
        ] as CFArray,
        locations: [0.0, 0.16, 0.48, 0.78]
    )
    private static let silverShadedBodyGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xBEBFC2).cgColor,
            RGBA.hex(0xDCDBD8).cgColor,
            RGBA.hex(0xF1F0EC).cgColor
        ] as CFArray,
        locations: [0.0, 0.48, 1.0]
    )
    private static let emeraldIrisGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x464A3D).cgColor, // Upper-lid smoky olive-charcoal shadow
            RGBA.hex(0x7A806B).cgColor, // Mid muted sage-olive iris
            RGBA.hex(0xA6AC96).cgColor, // Translucent celadon-sage lower glass glow
            RGBA.hex(0xB8BEAA).cgColor  // Crisp lower rim catchlight
        ] as CFArray,
        locations: [0.0, 0.34, 0.76, 1.0]
    )
    private static let wuhuaBodyGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xD7D9DE).cgColor, // Airy light silver-mist crown
            RGBA.hex(0xF1F0EC).cgColor, // Soft snow-milk neck & shoulders
            RGBA.hex(0xF9F8F4).cgColor  // Pure fluffy cream-white lower chest
        ] as CFArray,
        locations: [0.0, 0.42, 1.0]
    )
    private static let silverWuhuaLimbGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xF3F2EE, 0.0).cgColor,
            RGBA.hex(0xF3F2EE, 1.0).cgColor,
            RGBA.hex(0xFBFBF8, 1.0).cgColor
        ] as CFArray,
        locations: [0.0, 0.32, 0.72]
    )
    private static let silverShadedLimbGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xD8DCE0, 0.0).cgColor,
            RGBA.hex(0xD8DCE0, 1.0).cgColor,
            RGBA.hex(0xD8DCE0, 1.0).cgColor
        ] as CFArray,
        locations: [0.0, 0.32, 1.0]
    )
    private static let tabbyMittensLimbGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x4E473E, 0.0).cgColor,
            RGBA.hex(0x4E473E, 1.0).cgColor,
            RGBA.hex(0x4E473E, 1.0).cgColor
        ] as CFArray,
        locations: [0.0, 0.32, 1.0]
    )
    private static let tabbyMittensCuffGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xF8F7F3, 0.0).cgColor,
            RGBA.hex(0xF8F7F3, 1.0).cgColor
        ] as CFArray,
        locations: [0.60, 0.77]
    )
    private static let silverShadedCuffGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xF6F6F3, 0.0).cgColor,
            RGBA.hex(0xF6F6F3, 1.0).cgColor
        ] as CFArray,
        locations: [0.62, 0.78]
    )
    private static let silverWuhuaCuffGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xFBFBF8, 0.0).cgColor,
            RGBA.hex(0xFBFBF8, 1.0).cgColor
        ] as CFArray,
        locations: [0.62, 0.78]
    )
    private static let classicMittenCuffGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xF2EEE4, 0.0).cgColor,
            RGBA.hex(0xF2EEE4, 1.0).cgColor
        ] as CFArray,
        locations: [0.62, 0.78]
    )
    private static let tabbyNaonaoBodyGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x7A6F5C).cgColor, // Natural neutral olive-taupe Dragon Li crown
            RGBA.hex(0x6F6554).cgColor, // Balanced olive-taupe Dragon Li mid-torso
            RGBA.hex(0x635949).cgColor  // Deep olive-taupe Dragon Li base
        ] as CFArray,
        locations: [0.0, 0.48, 1.0]
    )
    private static let tabbyNaonaoLimbGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x6B6150, 0.0).cgColor,
            RGBA.hex(0x6B6150, 1.0).cgColor,
            RGBA.hex(0x746A58, 1.0).cgColor
        ] as CFArray,
        locations: [0.0, 0.30, 1.0]
    )
    private static let exoticMimiBodyGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x9E754E).cgColor, // Rich warm cinnamon-chestnut crown & shoulders
            RGBA.hex(0x8B6441).cgColor, // Warm toasted chestnut plush torso
            RGBA.hex(0x755133).cgColor  // Deep warm roasted-chestnut base
        ] as CFArray,
        locations: [0.0, 0.45, 1.0]
    )
    private static let exoticMimiLimbGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x865F3D, 0.0).cgColor,
            RGBA.hex(0x865F3D, 1.0).cgColor,
            RGBA.hex(0xA8825C, 1.0).cgColor
        ] as CFArray,
        locations: [0.0, 0.28, 0.88]
    )
    private static let mimiCopperIrisGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x8A420E).cgColor, // Deep toasted chestnut upper-lid shadow
            RGBA.hex(0x9E5014).cgColor, // Rich copper-amber mid-upper iris
            RGBA.hex(0xD4822A).cgColor, // Luminous toasted copper-amber lower iris
            RGBA.hex(0xE4983E).cgColor  // Warm honey-copper lower crescent rim
        ] as CFArray,
        locations: [0.0, 0.34, 0.76, 1.0]
    )
    private static let mimiCopperLimbalGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xD4822A, 0.0).cgColor,
            RGBA.hex(0x5C3312, 0.36).cgColor,
            RGBA.hex(0x2B190B, 0.88).cgColor
        ] as CFArray,
        locations: [0.0, 0.76, 1.0]
    )
    private static let naonaoJadeIrisGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x5B854B).cgColor, // Soft pine-jade upper shadow
            RGBA.hex(0x7AA665).cgColor, // Clear crystal jade mid-iris
            RGBA.hex(0xC4DF9A).cgColor, // Luminous pale mint-jade lower glow
            RGBA.hex(0xD8EEB5).cgColor  // Bright crystal-celadon lower rim
        ] as CFArray,
        locations: [0.0, 0.34, 0.78, 1.0]
    )
    private static let naonaoLimbalGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xC4DF9A, 0.0).cgColor,
            RGBA.hex(0x3D5432, 0.34).cgColor,
            RGBA.hex(0x192215, 0.86).cgColor
        ] as CFArray,
        locations: [0.0, 0.77, 1.0]
    )
    // 4 New Photo-Accurate Cats: Body, Limb, Cuff, Iris & Limbal Gradients (zero per-frame allocations!)
    private static let chinchillaYigeBodyGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xC8CFD7).cgColor, // Cool frosted silver-grey Persian crown
            RGBA.hex(0xD6DCE2).cgColor, // Soft cool silver-mist ruff
            RGBA.hex(0xEEF1F5).cgColor  // Bright cool frosted lower plush
        ] as CFArray,
        locations: [0.0, 0.38, 1.0]
    )
    private static let chinchillaYigeLimbGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xE8ECF0, 0.0).cgColor,
            RGBA.hex(0xE8ECF0, 1.0).cgColor,
            RGBA.hex(0xF2F5F8, 1.0).cgColor
        ] as CFArray,
        locations: [0.0, 0.30, 0.82]
    )
    private static let munchkinDobbyBodyGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xB8B5AE).cgColor, // Pewter-silver tabby crown
            RGBA.hex(0xACA69D).cgColor, // Soft pewter mid torso
            RGBA.hex(0x9E988F).cgColor  // Grounded pewter lower flanks
        ] as CFArray,
        locations: [0.0, 0.50, 1.0]
    )
    private static let munchkinDobbyLimbGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xACA69D, 0.0).cgColor,
            RGBA.hex(0xACA69D, 1.0).cgColor,
            RGBA.hex(0xB4AFA6, 1.0).cgColor
        ] as CFArray,
        locations: [0.0, 0.28, 1.0]
    )
    private static let munchkinDobbyCuffGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xF7F6F2, 0.0).cgColor,
            RGBA.hex(0xF7F6F2, 1.0).cgColor
        ] as CFArray,
        locations: [0.58, 0.76]
    )
    private static let goldenDatouBodyGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xDFB07A).cgColor, // Warm toasted apricot-honey crown
            RGBA.hex(0xE7BF8E).cgColor, // Soft honey-gold chonky torso
            RGBA.hex(0xF6EFE2).cgColor  // Vanilla-cream lower belly
        ] as CFArray,
        locations: [0.0, 0.44, 1.0]
    )
    private static let goldenDatouLimbGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xE7BF8E, 0.0).cgColor,
            RGBA.hex(0xE7BF8E, 1.0).cgColor,
            RGBA.hex(0xDFC199, 1.0).cgColor
        ] as CFArray,
        locations: [0.0, 0.28, 0.88]
    )
    private static let ragdollTagoreBodyGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xC8B9A6).cgColor, // Light oat-cream top crown rim
            RGBA.hex(0x8A725E).cgColor, // Soft walnut neck blend
            RGBA.hex(0x6B523F).cgColor, // Roasted walnut shoulders
            RGBA.hex(0x463326).cgColor  // Deep seal-brown lower flanks
        ] as CFArray,
        locations: [0.0, 0.28, 0.62, 1.0]
    )
    private static let ragdollTagoreLimbGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x2B1E18, 0.0).cgColor,
            RGBA.hex(0x2B1E18, 1.0).cgColor,
            RGBA.hex(0x241914, 1.0).cgColor
        ] as CFArray,
        locations: [0.0, 0.26, 1.0]
    )
    private static let ragdollTagoreCuffGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xFAF9F6, 0.0).cgColor,
            RGBA.hex(0xFAF9F6, 1.0).cgColor
        ] as CFArray,
        locations: [0.60, 0.76]
    )
    private static let yigeEmeraldIrisGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x2E594A).cgColor,
            RGBA.hex(0x5FA387).cgColor,
            RGBA.hex(0x8FD1B5).cgColor,
            RGBA.hex(0xB6E6D0).cgColor
        ] as CFArray,
        locations: [0.0, 0.34, 0.74, 1.0]
    )
    private static let yigeEmeraldLimbalGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x8FD1B5, 0.0).cgColor,
            RGBA.hex(0x2E594A, 0.36).cgColor,
            RGBA.hex(0x1B3028, 0.90).cgColor
        ] as CFArray,
        locations: [0.0, 0.74, 1.0]
    )
    private static let dobbySeafoamIrisGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x365950).cgColor,
            RGBA.hex(0x6FA193).cgColor,
            RGBA.hex(0x9EC8BA).cgColor,
            RGBA.hex(0xBEE0D4).cgColor
        ] as CFArray,
        locations: [0.0, 0.34, 0.74, 1.0]
    )
    private static let dobbySeafoamLimbalGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x9EC8BA, 0.0).cgColor,
            RGBA.hex(0x365950, 0.34).cgColor,
            RGBA.hex(0x1E332D, 0.88).cgColor
        ] as CFArray,
        locations: [0.0, 0.75, 1.0]
    )
    private static let datouLakeGreenIrisGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x2D4F46).cgColor,
            RGBA.hex(0x5E8F80).cgColor,
            RGBA.hex(0x8BBAA9).cgColor,
            RGBA.hex(0xAED4C5).cgColor
        ] as CFArray,
        locations: [0.0, 0.34, 0.74, 1.0]
    )
    private static let datouLakeGreenLimbalGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x8BBAA9, 0.0).cgColor,
            RGBA.hex(0x2D4F46, 0.34).cgColor,
            RGBA.hex(0x192F29, 0.88).cgColor
        ] as CFArray,
        locations: [0.0, 0.75, 1.0]
    )
    private static let tagoreOceanBlueIrisGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x1C436B).cgColor,
            RGBA.hex(0x3572A6).cgColor,
            RGBA.hex(0x63A4D4).cgColor,
            RGBA.hex(0x93C7EB).cgColor
        ] as CFArray,
        locations: [0.0, 0.34, 0.74, 1.0]
    )
    private static let tagoreOceanBlueLimbalGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x63A4D4, 0.0).cgColor,
            RGBA.hex(0x1C436B, 0.38).cgColor,
            RGBA.hex(0x0F243B, 0.90).cgColor
        ] as CFArray,
        locations: [0.0, 0.74, 1.0]
    )
    private static let goldBellGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xFFF6BF).cgColor,
            RGBA.hex(0xFFE066).cgColor,
            RGBA.hex(0xC98A18).cgColor,
            RGBA.hex(0x8E5B0B).cgColor
        ] as CFArray,
        locations: [0.0, 0.35, 0.78, 1.0]
    )
    private static let hollyBellGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xFFF8CC).cgColor,
            RGBA.hex(0xF7C948).cgColor,
            RGBA.hex(0xCC8A16).cgColor,
            RGBA.hex(0x875208).cgColor
        ] as CFArray,
        locations: [0.0, 0.36, 0.78, 1.0]
    )
    private static let santaVelvetGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xDF343F).cgColor,
            RGBA.hex(0xC9242E).cgColor,
            RGBA.hex(0x98161E).cgColor
        ] as CFArray,
        locations: [0.0, 0.48, 1.0]
    )
    private static let tangerineGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xFFD46B).cgColor,
            RGBA.hex(0xFF922B).cgColor,
            RGBA.hex(0xE8590C).cgColor
        ] as CFArray,
        locations: [0.0, 0.52, 1.0]
    )
    private static let crownGoldGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xFFF3B0).cgColor,
            RGBA.hex(0xFFD43B).cgColor,
            RGBA.hex(0xD49415).cgColor
        ] as CFArray,
        locations: [0.0, 0.50, 1.0]
    )
    private static let strawHatGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xF7DF97).cgColor,
            RGBA.hex(0xE6C16A).cgColor,
            RGBA.hex(0xCFA349).cgColor
        ] as CFArray,
        locations: [0.0, 0.55, 1.0]
    )
    private static let wuhuaIrisGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x224238).cgColor, // Deep sea-pine upper rim shadow
            RGBA.hex(0x467967).cgColor, // Photo-4 cool blue-green jade emerald
            RGBA.hex(0x74A893).cgColor, // Clear sea-glass emerald lower glow
            RGBA.hex(0x96C2B0).cgColor  // Bright lower crescent rim
        ] as CFArray,
        locations: [0.0, 0.35, 0.76, 1.0]
    )
    private static let emeraldLimbalGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x9EA48E, 0.0).cgColor,
            RGBA.hex(0x464A3D, 0.32).cgColor,
            RGBA.hex(0x1E201B, 0.82).cgColor
        ] as CFArray,
        locations: [0.0, 0.78, 1.0]
    )
    private static let yarnBallGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xFFB3A7).cgColor, // Subtle warm-peach upper highlight
            RGBA.hex(0xF27D72).cgColor, // Rich warm coral-pink body
            RGBA.hex(0xC8564D).cgColor  // Deeper coral-rose rim
        ] as CFArray,
        locations: [0.0, 0.56, 1.0]
    )
    private static let festiveYarnBallGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xEE525B).cgColor, // Warm velvet crimson upper highlight
            RGBA.hex(0xC9242E).cgColor, // Rich holiday crimson body
            RGBA.hex(0x8A141C).cgColor  // Deep berry-crimson rim
        ] as CFArray,
        locations: [0.0, 0.54, 1.0]
    )
    private static let butterflyUpperWingGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0x9AD4FF, 0.96).cgColor, // Soft sky-blue outer wing
            RGBA.hex(0xC7B8FF, 0.94).cgColor  // Pastel lavender inner wing
        ] as CFArray,
        locations: [0.0, 1.0]
    )
    private static let butterflyLowerWingGradient: CGGradient? = CGGradient(
        colorsSpace: sharedRGBSpace,
        colors: [
            RGBA.hex(0xFFE27A, 0.96).cgColor, // Warm pastel gold
            RGBA.hex(0xFFC86B, 0.94).cgColor  // Soft honey-amber edge
        ] as CFArray,
        locations: [0.0, 1.0]
    )
    private static let referenceHazelCollarGradient: CGGradient? = {
        func collarColor(t: CGFloat, alpha: CGFloat = 1.0) -> CGColor {
            let mix = t * t * (3.0 - 2.0 * t)
            return RGBA(
                (218.0 - 77.0 * mix) / 255.0,
                (178.0 - 33.0 * mix) / 255.0,
                (87.0 + 41.0 * mix) / 255.0,
                alpha
            ).cgColor
        }
        let colors: [CGColor] = [
            collarColor(t: 1.0, alpha: 1.0),
            collarColor(t: 0.75, alpha: 1.0),
            collarColor(t: 0.50, alpha: 1.0),
            collarColor(t: 0.25, alpha: 1.0),
            collarColor(t: 0.0, alpha: 0.0)
        ]
        let locations: [CGFloat] = [0.0, 0.25, 0.50, 0.75, 1.0]
        return CGGradient(colorsSpace: sharedRGBSpace, colors: colors as CFArray, locations: locations)
    }()

    // Pre-rendered @4x (104x104 BGRA8888) unclipped iris base sprite cache keyed by EyeColorTheme
    private static var irisSpriteCache: [EyeColorTheme: CGImage] = [:]

    private static func cachedIrisSprite(for theme: EyeColorTheme) -> CGImage? {
        if let hit = irisSpriteCache[theme] { return hit }
        let pxSize = 104 // 26x26pt @4x Retina
        let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
        guard let bctx = CGContext(
            data: nil,
            width: pxSize,
            height: pxSize,
            bitsPerComponent: 8,
            bytesPerRow: pxSize * 4,
            space: sharedRGBSpace,
            bitmapInfo: bitmapInfo
        ) else { return nil }

        let half = CGFloat(pxSize) * 0.5
        bctx.translateBy(x: half, y: half)
        bctx.scaleBy(x: half, y: -half)
        bctx.setAllowsAntialiasing(true)
        bctx.setShouldAntialias(true)

        eyePrimaryRGBA(theme).setFill(in: bctx)
        bctx.fill(CGRect(x: -1.0, y: -1.0, width: 2.0, height: 2.0))

        if theme == .siameseBlue, let irisGrad = siameseIrisGradient {
            bctx.drawLinearGradient(
                irisGrad,
                start: CGPoint(x: 0, y: -1.0),
                end: CGPoint(x: 0, y: 1.0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        } else if theme == .wuhuaEmerald, let irisGrad = wuhuaIrisGradient {
            bctx.drawLinearGradient(
                irisGrad,
                start: CGPoint(x: 0, y: -1.0),
                end: CGPoint(x: 0, y: 1.0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            if let limbalGrad = emeraldLimbalGradient {
                bctx.saveGState()
                bctx.scaleBy(x: 1.0, y: 12.0 / 11.5)
                bctx.drawRadialGradient(
                    limbalGrad,
                    startCenter: .zero, startRadius: 0,
                    endCenter: .zero, endRadius: 1.0,
                    options: [.drawsAfterEndLocation]
                )
                bctx.restoreGState()
            }
        } else if theme == .emeraldSilver, let irisGrad = emeraldIrisGradient {
            bctx.drawLinearGradient(
                irisGrad,
                start: CGPoint(x: 0, y: -1.0),
                end: CGPoint(x: 0, y: 1.0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            if let limbalGrad = emeraldLimbalGradient {
                bctx.saveGState()
                bctx.scaleBy(x: 1.0, y: 12.2 / 11.5)
                bctx.drawRadialGradient(
                    limbalGrad,
                    startCenter: .zero, startRadius: 0,
                    endCenter: .zero, endRadius: 1.0,
                    options: [.drawsAfterEndLocation]
                )
                bctx.restoreGState()
            }
        } else if theme == .mimiCopperAmber, let irisGrad = mimiCopperIrisGradient {
            bctx.drawLinearGradient(
                irisGrad,
                start: CGPoint(x: 0, y: -1.0),
                end: CGPoint(x: 0, y: 1.0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            if let limbalGrad = mimiCopperLimbalGradient {
                bctx.saveGState()
                bctx.scaleBy(x: 1.0, y: 9.0 / 8.2)
                bctx.drawRadialGradient(
                    limbalGrad,
                    startCenter: .zero, startRadius: 0,
                    endCenter: .zero, endRadius: 1.0,
                    options: [.drawsAfterEndLocation]
                )
                bctx.restoreGState()
            }
        } else if theme == .naonaoJadeGreen, let irisGrad = naonaoJadeIrisGradient {
            bctx.drawLinearGradient(
                irisGrad,
                start: CGPoint(x: 0, y: -1.0),
                end: CGPoint(x: 0, y: 1.0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            if let limbalGrad = naonaoLimbalGradient {
                bctx.saveGState()
                bctx.scaleBy(x: 1.0, y: 12.2 / 11.5)
                bctx.drawRadialGradient(
                    limbalGrad,
                    startCenter: .zero, startRadius: 0,
                    endCenter: .zero, endRadius: 1.0,
                    options: [.drawsAfterEndLocation]
                )
                bctx.restoreGState()
            }
        } else if theme == .yigeEmerald, let irisGrad = yigeEmeraldIrisGradient {
            bctx.drawLinearGradient(
                irisGrad,
                start: CGPoint(x: 0, y: -1.0),
                end: CGPoint(x: 0, y: 1.0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            if let limbalGrad = yigeEmeraldLimbalGradient {
                bctx.saveGState()
                bctx.scaleBy(x: 1.0, y: 12.0 / 11.4)
                bctx.drawRadialGradient(
                    limbalGrad,
                    startCenter: .zero, startRadius: 0,
                    endCenter: .zero, endRadius: 1.0,
                    options: [.drawsAfterEndLocation]
                )
                bctx.restoreGState()
            }
        } else if theme == .dobbySeafoam, let irisGrad = dobbySeafoamIrisGradient {
            bctx.drawLinearGradient(
                irisGrad,
                start: CGPoint(x: 0, y: -1.0),
                end: CGPoint(x: 0, y: 1.0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            if let limbalGrad = dobbySeafoamLimbalGradient {
                bctx.saveGState()
                bctx.scaleBy(x: 1.0, y: 12.0 / 11.4)
                bctx.drawRadialGradient(
                    limbalGrad,
                    startCenter: .zero, startRadius: 0,
                    endCenter: .zero, endRadius: 1.0,
                    options: [.drawsAfterEndLocation]
                )
                bctx.restoreGState()
            }
        } else if theme == .datouLakeGreen, let irisGrad = datouLakeGreenIrisGradient {
            bctx.drawLinearGradient(
                irisGrad,
                start: CGPoint(x: 0, y: -1.0),
                end: CGPoint(x: 0, y: 1.0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            if let limbalGrad = datouLakeGreenLimbalGradient {
                bctx.saveGState()
                bctx.scaleBy(x: 1.0, y: 12.1 / 11.5)
                bctx.drawRadialGradient(
                    limbalGrad,
                    startCenter: .zero, startRadius: 0,
                    endCenter: .zero, endRadius: 1.0,
                    options: [.drawsAfterEndLocation]
                )
                bctx.restoreGState()
            }
        } else if theme == .tagoreOceanBlue, let irisGrad = tagoreOceanBlueIrisGradient {
            bctx.drawLinearGradient(
                irisGrad,
                start: CGPoint(x: 0, y: -1.0),
                end: CGPoint(x: 0, y: 1.0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            if let limbalGrad = tagoreOceanBlueLimbalGradient {
                bctx.saveGState()
                bctx.scaleBy(x: 1.0, y: 12.0 / 11.4)
                bctx.drawRadialGradient(
                    limbalGrad,
                    startCenter: .zero, startRadius: 0,
                    endCenter: .zero, endRadius: 1.0,
                    options: [.drawsAfterEndLocation]
                )
                bctx.restoreGState()
            }
        }

        guard let img = bctx.makeImage() else { return nil }
        irisSpriteCache[theme] = img
        return img
    }

    // Pre-cached static CoatMark head/skull metadata & depths (zero per-frame heap array allocations!)
    private struct PreparedCoatMark {
        let mark: CoatMark
        let minY: CGFloat
        let depths: [CGFloat]
    }

    private struct PreparedCoatPattern {
        let marks: [PreparedCoatMark]
        let bibIndex: Int?
    }

    private static let preparedCoatPatterns: [CatCoatTheme: PreparedCoatPattern] = {
        var dict: [CatCoatTheme: PreparedCoatPattern] = [:]
        for coat in CatCoatTheme.allCases {
            let rawMarks = CoatPatterns.marks(for: coat)
            guard !rawMarks.isEmpty else { continue }
            var bibIdx: Int? = nil
            var prepared: [PreparedCoatMark] = []
            prepared.reserveCapacity(rawMarks.count)
            for (idx, rawMark) in rawMarks.enumerated() {
                let m: CoatMark
                if coat == .tabbyNaonao {
                    let xScale: CGFloat = rawMark.head ? 0.86 : 1.04
                    m = CoatMark(
                        head: rawMark.head,
                        skull: rawMark.skull,
                        clipToBib: rawMark.clipToBib,
                        width: rawMark.width,
                        rgb: rawMark.rgb,
                        alpha: rawMark.alpha,
                        points: rawMark.points.map { CGPoint(x: $0.x * xScale, y: $0.y) }
                    )
                } else {
                    m = rawMark
                }
                if bibIdx == nil && m.head && !m.skull && m.rgb == 0xF2EEE4 && m.points.contains(where: { abs($0.x) > 46 }) {
                    bibIdx = idx
                }
                var minY: CGFloat = .greatestFiniteMagnitude
                for pt in m.points where pt.y < minY {
                    minY = pt.y
                }
                if minY == .greatestFiniteMagnitude { minY = 0 }

                var depths: [CGFloat] = []
                if m.head && !m.skull && !m.clipToBib {
                    let whiteSurface = (m.rgb == 0xF2EEE4)
                    depths.reserveCapacity(m.points.count)
                    for pt in m.points {
                        if coat == .orangeWhite {
                            let radius = max(0, 1.0 - (pt.x / 46.0) * (pt.x / 46.0) - (pt.y / 40.0) * (pt.y / 40.0))
                            let surface = whiteSurface ? radius * radius * (3.0 - 2.0 * radius) : sqrt(radius)
                            depths.append(29.6 * surface)
                        } else {
                            depths.append(27.5)
                        }
                    }
                }
                prepared.append(PreparedCoatMark(mark: m, minY: minY, depths: depths))
            }
            dict[coat] = PreparedCoatPattern(marks: prepared, bibIndex: bibIdx)
        }
        return dict
    }()

    private static let tabbyTailRings: [CGFloat]        = [0.30, 0.50, 0.68, 0.85]
    private static let naonaoTailRings: [CGFloat]       = [0.26, 0.46, 0.65, 0.83]
    private static let exoticMimiTailRings: [CGFloat]   = [0.22, 0.42, 0.61, 0.80]
    private static let dobbyTailRings: [CGFloat]        = [0.24, 0.44, 0.64, 0.82]
    private static let wuhuaTailRings: [CGFloat]        = [0.54, 0.76]
    private static let silverShadedTailRings: [CGFloat] = [0.46, 0.68, 0.86]
    private static let defaultTailRings: [CGFloat]      = [0.50, 0.78]

    // Pre-rendered 64x64 grayscale radial falloff mask for zero-allocation radial glows of any color/radius
    private static let radialGlowMask: CGImage? = {
        let size = 64
        let center = CGFloat(size) * 0.5
        let maxR = center - 1.0
        var pixels = [UInt8](repeating: 0, count: size * size)
        for y in 0..<size {
            let dy = (CGFloat(y) + 0.5) - center
            for x in 0..<size {
                let dx = (CGFloat(x) + 0.5) - center
                let dist = hypot(dx, dy) / maxR
                if dist < 1.0 {
                    pixels[y * size + x] = UInt8((1.0 - dist) * 255.0 + 0.5)
                }
            }
        }
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(
            width: size,
            height: size,
            bitsPerComponent: 8,
            bitsPerPixel: 8,
            bytesPerRow: size,
            space: sharedGraySpace,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        )
    }()

    // Lightweight CoreText line cache replacing per-frame NSGraphicsContext + NSAttributedString allocations
    private static let fontKeyLegendSingle = NSFont.systemFont(ofSize: 5.2, weight: .semibold) as CTFont
    private static let fontKeyLegendMulti  = NSFont.systemFont(ofSize: 4.2, weight: .semibold) as CTFont
    private static let fontBadgeSingle     = NSFont.systemFont(ofSize: 11.5, weight: .bold) as CTFont
    private static let fontBadgeMulti      = NSFont.systemFont(ofSize: 10.0, weight: .bold) as CTFont
    private static let fontEditButton      = NSFont.systemFont(ofSize: 10.5, weight: .semibold) as CTFont
    private static let fontEditScale       = NSFont.monospacedDigitSystemFont(ofSize: 9.5, weight: .semibold) as CTFont
    private static let fontSleepZ          = NSFont.systemFont(ofSize: 12.0, weight: .bold) as CTFont
    private static let fontScarfBadge      = NSFont.systemFont(ofSize: 7.4, weight: .bold) as CTFont
    private static let fontFuCollarGlyph   = NSFont.systemFont(ofSize: 6.4, weight: .bold) as CTFont

    private static let cgColorWhite          = RGBA.white.cgColor
    private static let cgColorBadgeText      = RGBA(0.12, 0.12, 0.14, 1.0).cgColor
    private static let cgColorPermissionText = RGBA(0.95, 0.97, 0.90, 1.0).cgColor
    private static let cgColorKeyLegendDark      = RGBA(0.14, 0.14, 0.16, 0.78).cgColor
    private static let cgColorKeyLegendLight     = RGBA(0.88, 0.90, 0.92, 0.82).cgColor
    private static let cgColorKeyLegendHollyGold = RGBA.hex(0xE8C66A, 0.94).cgColor
    private static let cgColorKeyLegendHollyDark = RGBA.hex(0x2C221A, 0.86).cgColor
    private static let cgColorScarfGold      = RGBA.hex(0xF6D87E).cgColor
    private static let cgColorScarfShadow    = RGBA.hex(0x6B0A10, 0.86).cgColor
    private static let cgColorFuGold         = RGBA.hex(0xF0C54A).cgColor
    private static let cgColorFuGoldShadow   = RGBA.hex(0xC48F1B, 0.82).cgColor

    private struct TextCacheKey: Hashable {
        let text: String
        let styleID: Int
    }

    private struct CachedTextLine {
        let line: CTLine
        let width: CGFloat
        let ascent: CGFloat
        let descent: CGFloat
        let leading: CGFloat
        var height: CGFloat { ascent + descent + leading }
    }

    private static var textLineCache: [TextCacheKey: CachedTextLine] = [:]

    private static func makeTextLine(text: String, font: CTFont, color: CGColor?, useContextColor: Bool = false) -> CachedTextLine {
        var attrs: [CFString: Any] = [kCTFontAttributeName: font]
        if useContextColor {
            attrs[kCTForegroundColorFromContextAttributeName] = kCFBooleanTrue
        } else if let color {
            attrs[kCTForegroundColorAttributeName] = color
        }
        let attrStr = CFAttributedStringCreate(nil, text as CFString, attrs as CFDictionary)!
        let line = CTLineCreateWithAttributedString(attrStr)
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        var leading: CGFloat = 0
        let width = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))
        return CachedTextLine(line: line, width: width, ascent: ascent, descent: descent, leading: leading)
    }

    private static func cachedTextLine(_ text: String, styleID: Int) -> CachedTextLine {
        let key = TextCacheKey(text: text, styleID: styleID)
        if let hit = textLineCache[key] { return hit }
        if textLineCache.count >= 64 {
            textLineCache.removeAll(keepingCapacity: true)
        }
        let created: CachedTextLine
        switch styleID {
        case 0: created = makeTextLine(text: text, font: fontBadgeSingle, color: cgColorBadgeText)
        case 1: created = makeTextLine(text: text, font: fontBadgeMulti, color: cgColorBadgeText)
        case 2: created = makeTextLine(text: text, font: fontEditButton, color: cgColorWhite)
        case 3: created = makeTextLine(text: text, font: fontEditScale, color: cgColorWhite)
        case 4: created = makeTextLine(text: text, font: fontEditButton, color: cgColorPermissionText)
        case 6: created = makeTextLine(text: text, font: fontScarfBadge, color: cgColorScarfGold)
        case 7: created = makeTextLine(text: text, font: fontScarfBadge, color: cgColorScarfShadow)
        case 8: created = makeTextLine(text: text, font: fontFuCollarGlyph, color: cgColorFuGold)
        case 9: created = makeTextLine(text: text, font: fontFuCollarGlyph, color: cgColorFuGoldShadow)
        default: created = makeTextLine(text: text, font: fontSleepZ, color: nil, useContextColor: true)
        }
        textLineCache[key] = created
        return created
    }

    private static func drawCenteredTextLine(_ tl: CachedTextLine, in ctx: CGContext, centerX: CGFloat, centerY: CGFloat, yOffset: CGFloat = 0) {
        ctx.saveGState()
        ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        ctx.textPosition = CGPoint(
            x: centerX - tl.width * 0.5,
            y: centerY + (tl.ascent - tl.descent) * 0.5 + yOffset
        )
        CTLineDraw(tl.line, ctx)
        ctx.restoreGState()
    }

    static var permissionPillRect: CGRect {
        let w = CatPhysics.activeCanvasSize.width
        return CGRect(x: (w - 176) * 0.5, y: 294, width: 176, height: 22)
    }
    static var editFlipButtonRect: CGRect {
        let w = CatPhysics.activeCanvasSize.width
        return CGRect(x: w * 0.5 - 86, y: 12, width: 82, height: 24)
    }
    static var editDoneButtonRect: CGRect {
        let w = CatPhysics.activeCanvasSize.width
        return CGRect(x: w * 0.5 + 4, y: 12, width: 82, height: 24)
    }
    static var editCorners: [CGPoint] {
        let size = CatPhysics.activeCanvasSize
        return [
            CGPoint(x: 10, y: 10),                   // 0: top-left
            CGPoint(x: size.width - 10, y: 10),      // 1: top-right
            CGPoint(x: 10, y: size.height - 10),     // 2: bottom-left
            CGPoint(x: size.width - 10, y: size.height - 10) // 3: bottom-right
        ]
    }

    static func editScalePillRect(scale: CGFloat) -> CGRect {
        let size = CatPhysics.activeCanvasSize
        let scaleStr = String(format: "%.0f%%", scale * 100)
        let stl = cachedTextLine(scaleStr, styleID: 3)
        let pillW = max(40, stl.width + 14)
        let pillH = stl.height + 6
        return CGRect(x: size.width * 0.5 - pillW * 0.5, y: 298 - pillH * 0.5, width: pillW, height: pillH)
    }

    /// Edit-mode hit test in unflipped active canvas coordinates (360x320 solo, (368+spacing)x320 duo):
    /// 0..3 = corner resize handles, 10 = flip button, 11 = done button, 13 = scale reset badge, 12 = inside edit box, -1 = outside.
    static func hitTestEditOverlay(point p: CGPoint) -> Int {
        if editFlipButtonRect.insetBy(dx: -2, dy: -2).contains(p) { return 10 }
        if editDoneButtonRect.insetBy(dx: -2, dy: -2).contains(p) { return 11 }
        if editScalePillRect(scale: CatSettings.shared.scale).insetBy(dx: -4, dy: -4).contains(p) { return 13 }
        for (idx, c) in editCorners.enumerated() {
            if hypot(p.x - c.x, p.y - c.y) <= 18.0 { return idx }
        }
        let size = CatPhysics.activeCanvasSize
        if CGRect(x: 6, y: 6, width: size.width - 12, height: size.height - 12).contains(p) { return 12 }
        return -1
    }

    private static func headLift(for coat: CatCoatTheme) -> CGFloat {
        switch coat {
        case .siamese:        return -3.0
        case .exoticMimi:     return 4.5
        case .chinchillaYige: return 2.8
        case .munchkinDobby:  return 10.2
        case .goldenDatou:    return 2.2
        case .ragdollTagore:  return -0.5
        default:              return 0.0
        }
    }

    private static func headHitCenter(for physics: CatPhysics, coat: CatCoatTheme) -> CGPoint {
        let cx = CatPhysics.seatAnchor.x + physics.bodyShiftX.value
        let breath = physics.breathingOffset
        return CGPoint(x: cx + physics.bodyTilt.value * 42, y: 124 + headLift(for: coat) + physics.headOffsetY.value + breath)
    }

    /// Hit test in 360x320 logical canvas coordinates for smart click-through & petting.
    static func hitTest(point p: CGPoint, physics: CatPhysics, showPermissionPill: Bool) -> CatHitZone {
        if CatSettings.shared.effectiveChristmasActive {
            let stageRect = CGRect(origin: .zero, size: CatPhysics.soloCanvasSize)
            if ChristmasStageController.shared.hitTestInteractiveGiftOrKeepsake(at: p, stageRect: stageRect, isDuo: false) {
                return .christmasGift
            }
        }

        if showPermissionPill && permissionPillRect.insetBy(dx: -4, dy: -4).contains(p) {
            return .permissionPill
        }

        let cx = CatPhysics.seatAnchor.x + physics.bodyShiftX.value
        let isBellyUp = physics.bellyUpBlend > 0.35
        let headCenter = isBellyUp
            ? CGPoint(x: cx - 1.5, y: 118.5)
            : headHitCenter(for: physics, coat: CatSettings.shared.coatTheme)

        // Head hit ellipse (strictly on the cat's head — never overlaps keyboard)
        let hdx = (p.x - headCenter.x) / (isBellyUp ? 48.0 : 44.0)
        let hdy = (p.y - headCenter.y) / (isBellyUp ? 34.0 : 38.0)
        if hdx * hdx + hdy * hdy <= 1.0 {
            return .head
        }

        // Torso + keyboard area hit check (wider plush belly hitbox when belly-up!)
        let bdx = (p.x - cx) / (isBellyUp ? 68.0 : 58.0)
        let bdy = (p.y - (isBellyUp ? 184.0 : 196.0)) / (isBellyUp ? 60.0 : 56.0)
        if bdx * bdx + bdy * bdy <= 1.0 {
            return .body
        }

        // Mini keyboard & mouse / Magic Trackpad area (allows dragging by grabbing desk devices too)
        let usesTrackpad = CatSettings.shared.effectiveUsesTrackpad
        let kbRect = CGRect(x: usesTrackpad ? 48 : 58, y: 232, width: usesTrackpad ? 246 : 236, height: 68)
        if kbRect.contains(p) {
            return .body
        }

        return .none
    }

    /// Hit test in active canvas coordinates (360x320 solo, (368+spacing)x320 duo) distinguishing Left vs Right Buddy.
    static func hitTestDuo(
        point p: CGPoint,
        leftPhysics: CatPhysics,
        rightPhysics: CatPhysics,
        showPermissionPill: Bool
    ) -> (zone: CatHitZone, isPartner: Bool) {
        let settings = CatSettings.shared
        let isDuo = settings.duoMode
        if settings.effectiveChristmasActive {
            let stageRect = CGRect(origin: .zero, size: isDuo ? CatPhysics.duoCanvasSize : CatPhysics.soloCanvasSize)
            if ChristmasStageController.shared.hitTestInteractiveGiftOrKeepsake(at: p, stageRect: stageRect, isDuo: isDuo) {
                return (.christmasGift, false)
            }
        }

        if showPermissionPill && permissionPillRect.insetBy(dx: -4, dy: -4).contains(p) {
            return (.permissionPill, false)
        }

        guard isDuo else {
            return (hitTest(point: p, physics: leftPhysics, showPermissionPill: false), false)
        }

        let spacing = settings.duoSpacing.points
        let leftDuoX: CGFloat = 4.0
        let rightDuoX: CGFloat = 4.0 + spacing
        let kbDuoOffsetX: CGFloat = 4.0 + spacing * 0.5

        let leftPt = CGPoint(x: p.x - leftDuoX, y: p.y)
        let rightPt = CGPoint(x: p.x - rightDuoX, y: p.y)

        let lcx = CatPhysics.seatAnchor.x + leftPhysics.bodyShiftX.value
        let rcx = CatPhysics.seatAnchor.x + rightPhysics.bodyShiftX.value
        let leftBellyUp = leftPhysics.bellyUpBlend > 0.35
        let rightBellyUp = rightPhysics.bellyUpBlend > 0.35

        let leftHead = leftBellyUp
            ? CGPoint(x: lcx - 1.5, y: 118.5)
            : headHitCenter(for: leftPhysics, coat: settings.coatTheme)
        let rightHead = rightBellyUp
            ? CGPoint(x: rcx - 1.5, y: 118.5)
            : headHitCenter(for: rightPhysics, coat: settings.partnerCoatTheme)

        let lhd = pow((leftPt.x - leftHead.x) / (leftBellyUp ? 48.0 : 44.0), 2)
            + pow((leftPt.y - leftHead.y) / (leftBellyUp ? 34.0 : 38.0), 2)
        let rhd = pow((rightPt.x - rightHead.x) / (rightBellyUp ? 48.0 : 44.0), 2)
            + pow((rightPt.y - rightHead.y) / (rightBellyUp ? 34.0 : 38.0), 2)
        if lhd <= 1.0 || rhd <= 1.0 {
            return (.head, rhd < lhd)
        }

        let lbd = pow((leftPt.x - lcx) / (leftBellyUp ? 68.0 : 58.0), 2)
            + pow((leftPt.y - (leftBellyUp ? 184.0 : 196.0)) / (leftBellyUp ? 60.0 : 56.0), 2)
        let rbd = pow((rightPt.x - rcx) / (rightBellyUp ? 68.0 : 58.0), 2)
            + pow((rightPt.y - (rightBellyUp ? 184.0 : 196.0)) / (rightBellyUp ? 60.0 : 56.0), 2)
        if lbd <= 1.0 || rbd <= 1.0 {
            return (.body, rbd < lbd)
        }

        // Shared keyboard & mouse / Magic Trackpad area (centered at +kbDuoOffsetX in duo canvas)
        let usesTrackpad = settings.effectiveUsesTrackpad
        let kbRect = CGRect(x: (usesTrackpad ? 48.0 : 58.0) + kbDuoOffsetX, y: 232.0, width: usesTrackpad ? 246.0 : 236.0, height: 68.0)
        if kbRect.contains(p) {
            return (.body, false)
        }

        return (.none, false)
    }

    /// Draws ONLY pointer device (mini mouse or 2.5D Magic Trackpad) + angled 65% mechanical keyboard
    /// in active logical canvas coordinates (`360x320` solo, `(368+spacing)x320` duo), handling `flipped` mirror and `kbOffsetX` identically to `draw`.
    static func drawDeskLayer(
        in ctx: CGContext,
        physics: CatPhysics,
        isDuo: Bool,
        flipped: Bool
    ) {
        ctx.saveGState()
        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)

        let settings = CatSettings.shared
        let spacing = settings.duoSpacing.points
        let kbDuoOffsetX: CGFloat = 4.0 + spacing * 0.5
        let canvasWidth = isDuo ? CatPhysics.duoCanvasSize.width : CatPhysics.soloCanvasSize.width
        if flipped {
            ctx.translateBy(x: canvasWidth, y: 0)
            ctx.scaleBy(x: -1, y: 1)
        }

        let kbOffsetX: CGFloat = isDuo ? kbDuoOffsetX : 0.0
        if kbOffsetX != 0 {
            ctx.translateBy(x: kbOffsetX, y: 0)
        }
        let usesTrackpad = settings.effectiveUsesTrackpad
        if usesTrackpad {
            drawTrackpad(in: ctx, physics: physics, theme: settings.keyboardTheme, eyeTheme: settings.eyeTheme)
        } else {
            drawMouse(in: ctx, physics: physics, theme: settings.keyboardTheme)
        }
        drawKeyboard(
            in: ctx,
            physics: physics,
            theme: settings.keyboardTheme,
            eyeTheme: settings.eyeTheme,
            showLegends: settings.showKeyLegends,
            flipped: flipped,
            marquee: physics.isMarqueeAnimating
        )
        if settings.effectiveChristmasActive && settings.christmasDeskDecor {
            ChristmasStageRenderer.drawDeskFestiveProps(
                in: ctx,
                controller: ChristmasStageController.shared,
                physics: physics,
                isDuo: isDuo
            )
        }
        ctx.restoreGState()
    }

    /// Draws ONE buddy (`drawBuddy`) at `xOffset` (`0` solo; `4.0` left, `4.0 + spacing` right in duo)
    /// in active logical canvas coordinates, respecting `flipped` mirror identically to `draw`.
    static func drawBuddyLayer(
        in ctx: CGContext,
        physics: CatPhysics,
        coat: CatCoatTheme,
        eyeTheme: EyeColorTheme,
        xOffset: CGFloat,
        canvasWidth: CGFloat,
        flipped: Bool,
        skipOverriddenPaws: Bool
    ) {
        ctx.saveGState()
        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)

        if flipped {
            ctx.translateBy(x: canvasWidth, y: 0)
            ctx.scaleBy(x: -1, y: 1)
        }
        if xOffset != 0 {
            ctx.translateBy(x: xOffset, y: 0)
        }
        drawBuddy(
            in: ctx,
            physics: physics,
            coat: coat,
            eyeTheme: eyeTheme,
            isFlipped: flipped,
            skipOverriddenPaws: skipOverriddenPaws
        )
        ctx.restoreGState()
    }

    /// Draws ONLY foreground overlay elements: overridden Duo paws, `duoSparks`, `floatingKeycaps`,
    /// `drawEditOverlay` (when `isEditMode`), and `drawPermissionPill` (when `showPermissionPill`).
    static func drawOverlayLayer(
        in ctx: CGContext,
        leftPhysics: CatPhysics,
        rightPhysics: CatPhysics?,
        duoSparks: [DuoSpark],
        showPermissionPill: Bool,
        permissionPillText: String = L10n.permissionPillNeedsPermission
    ) {
        ctx.saveGState()
        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)

        let settings = CatSettings.shared
        let isDuo = settings.duoMode && rightPhysics != nil
        let spacing = settings.duoSpacing.points
        let leftDuoX: CGFloat = 4.0
        let rightDuoX: CGFloat = 4.0 + spacing
        let kbDuoOffsetX: CGFloat = 4.0 + spacing * 0.5
        let canvasSize = isDuo ? CatPhysics.duoCanvasSize : CatPhysics.soloCanvasSize
        let flipped = settings.flipHorizontal
        let kbOffsetX: CGFloat = isDuo ? kbDuoOffsetX : 0.0

        let hasOverriddenPaws = isDuo && (
            leftPhysics.duoPawOverride.left != nil
            || leftPhysics.duoPawOverride.right != nil
            || (rightPhysics?.duoPawOverride.left != nil)
            || (rightPhysics?.duoPawOverride.right != nil)
        )
        let hasMirroredOverlay = hasOverriddenPaws || !duoSparks.isEmpty || !leftPhysics.floatingKeycaps.isEmpty

        if hasMirroredOverlay {
            ctx.saveGState()
            if flipped {
                ctx.translateBy(x: canvasSize.width, y: 0)
                ctx.scaleBy(x: -1, y: 1)
            }

            if isDuo, let rightPhysics {
                if leftPhysics.duoPawOverride.left != nil || leftPhysics.duoPawOverride.right != nil {
                    ctx.saveGState()
                    ctx.translateBy(x: leftDuoX, y: 0)
                    drawOverriddenDuoPaws(in: ctx, physics: leftPhysics, coat: settings.coatTheme)
                    ctx.restoreGState()
                }
                if rightPhysics.duoPawOverride.left != nil || rightPhysics.duoPawOverride.right != nil {
                    ctx.saveGState()
                    ctx.translateBy(x: rightDuoX, y: 0)
                    drawOverriddenDuoPaws(in: ctx, physics: rightPhysics, coat: settings.partnerCoatTheme)
                    ctx.restoreGState()
                }
            }

            if !duoSparks.isEmpty {
                drawDuoSparks(in: ctx, sparks: duoSparks)
            }

            if !leftPhysics.floatingKeycaps.isEmpty {
                ctx.saveGState()
                if kbOffsetX != 0 { ctx.translateBy(x: kbOffsetX, y: 0) }
                drawFloatingKeycaps(in: ctx, physics: leftPhysics)
                ctx.restoreGState()
            }

            ctx.restoreGState()
        }

        if settings.effectiveChristmasActive {
            ChristmasStageRenderer.drawForegroundOverlay(
                in: ctx,
                controller: ChristmasStageController.shared,
                isDuo: isDuo,
                canvasSize: canvasSize,
                flipped: flipped
            )
        }

        if settings.isEditMode {
            drawEditOverlay(in: ctx, scale: settings.scale)
        }

        if showPermissionPill {
            drawPermissionPill(in: ctx, text: permissionPillText)
        }

        ctx.restoreGState()
    }

    /// Main 60fps draw routine in flipped active logical coordinate space (360x320 solo, (368+spacing)x320 duo).
    static func draw(
        in ctx: CGContext,
        physics: CatPhysics,
        showPermissionPill: Bool,
        permissionPillText: String = L10n.permissionPillNeedsPermission,
        partnerPhysics: CatPhysics? = nil,
        duoSparks: [DuoSpark] = []
    ) {
        let settings = CatSettings.shared
        let isDuo = settings.duoMode && partnerPhysics != nil
        let spacing = settings.duoSpacing.points
        let leftDuoX: CGFloat = 4.0
        let rightDuoX: CGFloat = 4.0 + spacing
        let kbDuoOffsetX: CGFloat = 4.0 + spacing * 0.5
        let kbOffsetX: CGFloat = isDuo ? kbDuoOffsetX : 0.0
        _ = kbOffsetX
        let canvasWidth = isDuo ? CatPhysics.duoCanvasSize.width : CatPhysics.soloCanvasSize.width
        let flipped = settings.flipHorizontal

        drawDeskLayer(in: ctx, physics: physics, isDuo: isDuo, flipped: flipped)

        if isDuo, let rightPhysics = partnerPhysics {
            drawBuddyLayer(
                in: ctx,
                physics: physics,
                coat: settings.coatTheme,
                eyeTheme: settings.eyeTheme,
                xOffset: leftDuoX,
                canvasWidth: canvasWidth,
                flipped: flipped,
                skipOverriddenPaws: true
            )
            drawBuddyLayer(
                in: ctx,
                physics: rightPhysics,
                coat: settings.partnerCoatTheme,
                eyeTheme: settings.partnerEyeTheme,
                xOffset: rightDuoX,
                canvasWidth: canvasWidth,
                flipped: flipped,
                skipOverriddenPaws: true
            )
        } else {
            drawBuddyLayer(
                in: ctx,
                physics: physics,
                coat: settings.coatTheme,
                eyeTheme: settings.eyeTheme,
                xOffset: 0.0,
                canvasWidth: canvasWidth,
                flipped: flipped,
                skipOverriddenPaws: false
            )
        }

        drawOverlayLayer(
            in: ctx,
            leftPhysics: physics,
            rightPhysics: isDuo ? partnerPhysics : nil,
            duoSparks: isDuo ? duoSparks : [],
            showPermissionPill: showPermissionPill,
            permissionPillText: permissionPillText
        )
    }

    private enum FrontPawDrawFilter {
        case all
        case skipOverridden
        case overriddenOnly
    }

    private static func drawBuddy(
        in ctx: CGContext,
        physics: CatPhysics,
        coat: CatCoatTheme,
        eyeTheme: EyeColorTheme,
        isFlipped: Bool,
        skipOverriddenPaws: Bool = false
    ) {
        let breath = physics.breathingOffset
        let scruff = max(0, min(1, physics.scruffDrag.value))
        let lie = max(0, min(1, physics.lieIntensity.value))
        let dizzy = max(0, min(1, physics.dizzyIntensity.value))
        let lieS = lie * lie * (3.0 - 2.0 * lie)
        // Dizzy has 2 stages: [0.12..0.50] upright stars + spiral eyes + wobble; [0.50..1.0] smooth sideways collapse onto keyboard!
        let dizzyFallRaw = max(0, min(1, (dizzy - 0.50) / 0.50))
        let dizzyFall = dizzyFallRaw * dizzyFallRaw * (3.0 - 2.0 * dizzyFallRaw)
        let preWobble = max(0, min(1, (dizzy - 0.12) / 0.38)) * (1.0 - dizzyFall)

        let seatX = CatPhysics.seatAnchor.x + physics.bodyShiftX.value
        let seatY = CatPhysics.seatAnchor.y - scruff * 22.0 + lieS * 10.0

        // Front-facing dangling "Long Cat" scruff-drag pose!
        if scruff > 0.15 {
            drawScruffDragBuddy(
                in: ctx,
                seatX: seatX,
                physics: physics,
                coat: coat,
                eyeTheme: eyeTheme,
                scruff: scruff,
                isFlipped: isFlipped
            )
            if !physics.sparkles.isEmpty {
                drawSparkles(in: ctx, physics: physics, eyeTheme: eyeTheme, isFlipped: isFlipped)
            }
            if !physics.musicNotes.isEmpty {
                drawMusicNotes(in: ctx, physics: physics, eyeTheme: eyeTheme, isFlipped: isFlipped)
            }
            return
        }

        // Milkee signature Belly-Up Cute pose (.bellyUpCute) with smooth squash/roll transition during bellyUpBlend < 0.25!
        let bellyBlend = max(0, min(1, physics.bellyUpBlend))
        if bellyBlend >= 0.25 {
            drawBellyUpBuddy(
                in: ctx,
                seatX: seatX,
                physics: physics,
                coat: coat,
                eyeTheme: eyeTheme,
                blend: bellyBlend,
                isFlipped: isFlipped
            )
            if !physics.sparkles.isEmpty {
                drawSparkles(in: ctx, physics: physics, eyeTheme: eyeTheme, isFlipped: isFlipped)
            }
            if !physics.musicNotes.isEmpty {
                drawMusicNotes(in: ctx, physics: physics, eyeTheme: eyeTheme, isFlipped: isFlipped)
            }
            return
        }

        let isRollingIntoBelly = bellyBlend > 0.01
        if isRollingIntoBelly {
            let rollT = bellyBlend / 0.25
            let rollSmooth = rollT * rollT * (3.0 - 2.0 * rollT)
            ctx.saveGState()
            ctx.setAlpha(max(0, 1.0 - rollSmooth * 0.92))
            ctx.translateBy(x: seatX, y: seatY - 24.0)
            ctx.rotate(by: rollSmooth * 0.14)
            ctx.scaleBy(x: 1.0 + rollSmooth * 0.10, y: 1.0 - rollSmooth * 0.14)
            ctx.translateBy(x: -seatX, y: -(seatY - 24.0))
        }

        // Rigid-body wobble (pre-dizzy) -> natural sideways collapse onto the keyboard (dizzy >= 0.5)
        let fallAngle: CGFloat = -dizzyFall * 1.46 + sin(physics.time * 9.5) * 0.16 * preWobble
        let fallShiftX: CGFloat = dizzyFall * 56.0
        let fallShiftY: CGFloat = dizzyFall * 20.0
        let baseHead = headPosition(physics, coat: coat)
        let sleepHeadDrop: CGFloat = (coat == .munchkinDobby)
            ? 52.0
            : (coat == .chinchillaYige ? 57.9 : 60.0)
        let localHeadCenter = CGPoint(x: baseHead.x - lieS * 4.0, y: baseHead.y + lieS * sleepHeadDrop)
        let drawBlackRim = (coat == .classicBlack)
        let tailInFront = (physics.tailTyping.value >= 0.5) || (lieS >= 0.45)

        ctx.saveGState()
        if dizzy > 0.01 {
            ctx.translateBy(x: seatX + fallShiftX, y: seatY + fallShiftY)
            ctx.rotate(by: fallAngle)
            ctx.translateBy(x: -seatX, y: -seatY)
        }

        // Pass 1: crisp outer white outline for Classic Black Cat so it pops cleanly on dark backgrounds with zero internal seams
        if drawBlackRim {
            drawTail(in: ctx, physics: physics, coat: coat, outlineOnly: true)
            drawEarsLayer(in: ctx, center: localHeadCenter, physics: physics, coat: coat, outlineOnly: true)
            drawUnifiedSilhouette(
                in: ctx,
                seatX: seatX,
                seatY: seatY,
                headCenter: localHeadCenter,
                breath: breath,
                physics: physics,
                coat: coat,
                outlineOnly: true
            )
        }

        if !tailInFront {
            drawTail(in: ctx, physics: physics, coat: coat)
        }

        // 4. 3D-Projected Ears (behind crown silhouette so Siamese seal-point ears emerge cleanly from cream skull!)
        drawEarsLayer(in: ctx, center: localHeadCenter, physics: physics, coat: coat)

        // 5. Unified C1-Continuous Head + Neck + Pear Torso Silhouette + Siamese 2.5D Face Mask
        drawUnifiedSilhouette(
            in: ctx,
            seatX: seatX,
            seatY: seatY,
            headCenter: localHeadCenter,
            breath: breath,
            physics: physics,
            coat: coat
        )

        // 5a. Christmas Mode Cozy Sleeping Nordic Blanket over curled lower torso (head, neckwear, paws & wrapped tail stay in front!)
        if CatSettings.shared.effectiveChristmasActive && CatSettings.shared.christmasInteractions && lieS > 0.55 {
            ChristmasStageRenderer.drawSleepingNordicBlanket(
                in: ctx,
                seatX: seatX,
                seatY: seatY,
                lieS: lieS,
                bodySquash: physics.bodySquash.value,
                bodyTilt: physics.bodyTilt.value,
                coat: coat,
                headCenter: localHeadCenter
            )
        }

        // 5b. Wearable Neck Accessories (scarves & collars hugging neck under chin & whiskers!)
        if physics.assignedAccessory != .none {
            drawNeckAccessory(
                in: ctx,
                seatX: seatX,
                seatY: seatY,
                headCenter: localHeadCenter,
                breath: breath,
                physics: physics,
                coat: coat,
                isFlipped: isFlipped
            )
        }

        // 6. Hind Foot (3rd simultaneous key easter egg!)
        if physics.hindFootActive.value > 0.03 {
            drawHindFoot(in: ctx, seatX: seatX, seatY: seatY, physics: physics, coat: coat)
        }

        // 7. 2.5D Turning Head Features: Luminous Eyes & Whiskers
        drawHeadFeatures(in: ctx, center: localHeadCenter, physics: physics, eyeTheme: eyeTheme, coat: coat)

        // 7a. Wearable 2.5D Hats (tangerine, frog beanie, pom beanie, crown, straw hat!)
        if physics.assignedHat != .none {
            drawHat(in: ctx, center: localHeadCenter, physics: physics, coat: coat)
        }

        // 7b. 2.5D Cushioned Music Headphones (when system audio is playing!)
        if physics.musicHeadphoneIntensity.value > 0.02 {
            drawHeadphones(in: ctx, center: localHeadCenter, physics: physics, eyeTheme: eyeTheme, coat: coat)
        }

        // 7c. Cute pastel cat-food bowl/pouch peeking beside keyboard (behind scooping paw during .snackMunch!)
        if physics.isSoloPlaying && physics.soloPlayKind == .snackMunch {
            drawSnackMunchBowl(in: ctx, physics: physics)
        }

        // 8. Front Arms / Paws (over torso & keyboard/mouse with crisp separation outlines / Siamese chocolate socks!)
        drawFrontPaws(
            in: ctx,
            seatX: seatX,
            seatY: seatY,
            breath: breath,
            physics: physics,
            coat: coat,
            pawFilter: skipOverriddenPaws ? .skipOverridden : .all
        )

        if tailInFront {
            drawTail(in: ctx, physics: physics, coat: coat)
        }

        ctx.restoreGState()

        if isRollingIntoBelly {
            ctx.restoreGState()
            drawBellyUpBuddy(
                in: ctx,
                seatX: seatX,
                physics: physics,
                coat: coat,
                eyeTheme: eyeTheme,
                blend: bellyBlend,
                isFlipped: isFlipped
            )
        }

        // Upright orbiting golden dizzy stars floating right above the head (appear FIRST before falling!)
        if dizzy > 0.10 {
            let relX = localHeadCenter.x - seatX
            let relY = localHeadCenter.y - seatY
            let worldHeadX = seatX + fallShiftX + relX * cos(fallAngle) - relY * sin(fallAngle)
            let worldHeadY = seatY + fallShiftY + relX * sin(fallAngle) + relY * cos(fallAngle)
            let dAlpha = min(1.0, (dizzy - 0.10) / 0.22)
            let starLift: CGFloat = 42.0 + dizzyFall * 10.0
            ctx.saveGState()
            ctx.translateBy(x: worldHeadX, y: worldHeadY - starLift)
            for i in 0..<3 {
                let ang = physics.dizzyPhase * 0.85 + CGFloat(i) * (.pi * 2.0 / 3.0)
                let sx = cos(ang) * 26.0
                let sy = sin(ang) * 6.5
                let r: CGFloat = 4.4 * (0.75 + 0.25 * sin(ang))
                ctx.saveGState()
                ctx.translateBy(x: sx, y: sy)
                ctx.rotate(by: physics.dizzyPhase + CGFloat(i))
                ctx.setFillColor(red: 1.0, green: 0.86, blue: 0.22, alpha: 0.96 * dAlpha)
                let star = CGMutablePath()
                for k in 0..<8 {
                    let rad = (k % 2 == 0) ? r : r * 0.42
                    let a = CGFloat(k) * .pi * 0.25
                    let pt = CGPoint(x: cos(a) * rad, y: sin(a) * rad)
                    if k == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
                }
                star.closeSubpath()
                ctx.addPath(star)
                ctx.fillPath()
                ctx.restoreGState()
            }
            ctx.restoreGState()
        }

        // 8b. Solo Play Pure-Vector Props (Yarn Ball, Butterfly & Milkee Kibble Handful + Crumbs, drawn cleanly above keyboard & buddy)
        if physics.isSoloPlaying {
            drawSoloPlayProps(in: ctx, physics: physics, coat: coat, headCenter: localHeadCenter)
        }

        // 9. Subtle Petting Sparkles / Sleep Z & Floating Music Notes (in buddy-local space)
        if !physics.sparkles.isEmpty {
            drawSparkles(in: ctx, physics: physics, eyeTheme: eyeTheme, isFlipped: isFlipped)
        }
        if !physics.musicNotes.isEmpty {
            drawMusicNotes(in: ctx, physics: physics, eyeTheme: eyeTheme, isFlipped: isFlipped)
        }
    }

    /// Overlay pass drawing ONLY active `duoPawOverride` front paw(s) on top of both buddies' bodies/heads.
    private static func drawOverriddenDuoPaws(
        in ctx: CGContext,
        physics: CatPhysics,
        coat: CatCoatTheme
    ) {
        guard physics.duoPawOverride.left != nil || physics.duoPawOverride.right != nil else { return }
        let scruff = max(0, min(1, physics.scruffDrag.value))
        guard scruff <= 0.15, physics.bellyUpBlend <= 0.25 else { return }

        let breath = physics.breathingOffset
        let lie = max(0, min(1, physics.lieIntensity.value))
        let dizzy = max(0, min(1, physics.dizzyIntensity.value))
        let lieS = lie * lie * (3.0 - 2.0 * lie)
        let dizzyFallRaw = max(0, min(1, (dizzy - 0.50) / 0.50))
        let dizzyFall = dizzyFallRaw * dizzyFallRaw * (3.0 - 2.0 * dizzyFallRaw)
        let preWobble = max(0, min(1, (dizzy - 0.12) / 0.38)) * (1.0 - dizzyFall)

        let seatX = CatPhysics.seatAnchor.x + physics.bodyShiftX.value
        let seatY = CatPhysics.seatAnchor.y - scruff * 22.0 + lieS * 10.0

        ctx.saveGState()
        if dizzy > 0.01 {
            let fallAngle: CGFloat = -dizzyFall * 1.46 + sin(physics.time * 9.5) * 0.16 * preWobble
            let fallShiftX: CGFloat = dizzyFall * 56.0
            let fallShiftY: CGFloat = dizzyFall * 20.0
            ctx.translateBy(x: seatX + fallShiftX, y: seatY + fallShiftY)
            ctx.rotate(by: fallAngle)
            ctx.translateBy(x: -seatX, y: -seatY)
        }
        drawFrontPaws(
            in: ctx,
            seatX: seatX,
            seatY: seatY,
            breath: breath,
            physics: physics,
            coat: coat,
            pawFilter: .overriddenOnly
        )
        ctx.restoreGState()
    }

    // MARK: - 2.5D Music Headphones & Floating Notes

    private static func drawHeadphones(
        in ctx: CGContext,
        center: CGPoint,
        physics: CatPhysics,
        eyeTheme: EyeColorTheme,
        coat: CatCoatTheme
    ) {
        let intensity = max(0, min(1, physics.musicHeadphoneIntensity.value))
        guard intensity > 0.02 else { return }

        let yawRad = physics.headYaw.value * 0.50
        let pitchRad = physics.headPitch.value * 0.36
        let isExotic = (coat == .exoticMimi)
        let isChubby = (coat == .silverShaded)
        let isWuhua = (coat == .silverWuhua)
        let isNaonao = (coat == .tabbyNaonao)
        let isSlim = (coat == .tabbyMittens)
        let isYige = (coat == .chinchillaYige)
        let isDobby = (coat == .munchkinDobby)
        let isDatou = (coat == .goldenDatou)
        let isTagore = (coat == .ragdollTagore)

        let spreadX: CGFloat = isDatou ? 51.6 : (isExotic ? 49.8 : (isYige ? 49.2 : (isChubby ? 48.0 : (isTagore ? 47.6 : (isWuhua ? 45.2 : (isDobby ? 44.6 : (isNaonao ? 38.2 : (isSlim ? 39.2 : 43.0))))))))
        let crownY: CGFloat = isDatou ? -37.2 : (isExotic ? -33.8 : (isYige ? -34.2 : (isDobby ? -34.8 : (isTagore ? -35.6 : (isChubby ? -36.5 : (isWuhua ? -36.0 : (isNaonao ? -33.8 : -35.5)))))))
        let dropY = (1.0 - intensity) * -14.0
        let pulse = 0.55 + 0.45 * (0.5 + 0.5 * sin(physics.musicBeatPhase * 2.0))
        let accent = eyePrimaryRGBA(eyeTheme)
        let glow = eyeGlowRGBA(eyeTheme)

        ctx.saveGState()
        ctx.setAlpha(intensity)
        ctx.translateBy(x: center.x, y: center.y + dropY)
        ctx.rotate(by: physics.headTilt.value)

        let leftCup = projectHead3D(x: -spreadX, y: -2.0, z: 4.0, yawRad: yawRad, pitchRad: pitchRad)
        let rightCup = projectHead3D(x: spreadX, y: -2.0, z: 4.0, yawRad: yawRad, pitchRad: pitchRad)
        var crownTopPt: CGPoint?
        var leftCtrlPt: CGPoint?
        var rightCtrlPt: CGPoint?

        // Omit top headband arc when wearing a hat so hats never collide with headphones!
        if physics.assignedHat == .none {
            let crownTop = projectHead3D(x: 0, y: crownY, z: 6.0, yawRad: yawRad, pitchRad: pitchRad).pt
            let leftCtrl = projectHead3D(x: -spreadX * 0.88, y: crownY * 0.92, z: 5.0, yawRad: yawRad, pitchRad: pitchRad).pt
            let rightCtrl = projectHead3D(x: spreadX * 0.88, y: crownY * 0.92, z: 5.0, yawRad: yawRad, pitchRad: pitchRad).pt
            crownTopPt = crownTop
            leftCtrlPt = leftCtrl
            rightCtrlPt = rightCtrl

            // Sleek arched headband over the crown
            let band = CGMutablePath()
            band.move(to: leftCup.pt)
            band.addQuadCurve(to: crownTop, control: leftCtrl)
            band.addQuadCurve(to: rightCup.pt, control: rightCtrl)

            RGBA.hex(0x1D1F24, 0.96).setStroke(in: ctx)
            ctx.setLineWidth(5.4)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.addPath(band)
            ctx.strokePath()

            // Soft cushioned top highlight along the headband
            RGBA.hex(0x4E535E, 0.72).setStroke(in: ctx)
            ctx.setLineWidth(1.8)
            ctx.addPath(band)
            ctx.strokePath()
        }

        // 2.5D cushioned earcups (draw farther earcup first if turning)
        func drawCup(_ proj: (pt: CGPoint, z: CGFloat), sign: CGFloat) {
            let depthScale = max(0.76, min(1.08, 0.92 + proj.z * 0.008))
            let cupW: CGFloat = 10.5 * depthScale
            let cupH: CGFloat = 21.0 * depthScale
            ctx.saveGState()
            ctx.translateBy(x: proj.pt.x, y: proj.pt.y)
            ctx.rotate(by: -sign * 0.08)

            // Inner plush ear cushion hugging the head
            let padRect = CGRect(x: -cupW * 0.55 - sign * 2.2, y: -cupH * 0.46, width: cupW * 0.85, height: cupH * 0.92)
            let padPath = CGPath(roundedRect: padRect, cornerWidth: cupW * 0.36, cornerHeight: cupW * 0.36, transform: nil)
            RGBA.hex(0x32363E, 0.96).setFill(in: ctx)
            ctx.addPath(padPath)
            ctx.fillPath()

            // Outer sleek matte shell
            let shellRect = CGRect(x: -cupW * 0.5 + sign * 1.4, y: -cupH * 0.5, width: cupW, height: cupH)
            let shellPath = CGPath(roundedRect: shellRect, cornerWidth: cupW * 0.46, cornerHeight: cupW * 0.46, transform: nil)
            RGBA.hex(0x1B1D22, 0.98).setFill(in: ctx)
            ctx.addPath(shellPath)
            ctx.fillPath()

            RGBA.hex(0x555B68, 0.65).setStroke(in: ctx)
            ctx.setLineWidth(0.95)
            ctx.addPath(shellPath)
            ctx.strokePath()

            // Subtle pulsing eye-theme LED ring + soft radial glow
            let ringRect = shellRect.insetBy(dx: 2.3, dy: 4.0)
            let ringPath = CGPath(roundedRect: ringRect, cornerWidth: ringRect.width * 0.45, cornerHeight: ringRect.width * 0.45, transform: nil)
            accent.withAlpha(0.55 + 0.42 * pulse).setStroke(in: ctx)
            ctx.setLineWidth(1.55)
            ctx.addPath(ringPath)
            ctx.strokePath()

            drawRadialGlow(
                in: ctx,
                center: CGPoint(x: shellRect.midX, y: shellRect.midY),
                radius: 10.5 + 3.0 * pulse,
                color: glow.withAlpha(0.24 * pulse)
            )
            ctx.restoreGState()
        }

        if leftCup.z < rightCup.z {
            drawCup(leftCup, sign: -1)
            drawCup(rightCup, sign: 1)
        } else {
            drawCup(rightCup, sign: 1)
            drawCup(leftCup, sign: -1)
        }

        if CatSettings.shared.effectiveChristmasActive {
            ChristmasStageRenderer.drawFestiveEarmuffAccents(
                in: ctx,
                leftCup: leftCup,
                rightCup: rightCup,
                crownTop: crownTopPt,
                leftCtrl: leftCtrlPt,
                rightCtrl: rightCtrlPt,
                hasHat: physics.assignedHat != .none
            )
        }

        ctx.restoreGState()
    }

    private static func drawMusicNotes(
        in ctx: CGContext,
        physics: CatPhysics,
        eyeTheme: EyeColorTheme,
        isFlipped: Bool
    ) {
        let primary = eyePrimaryRGBA(eyeTheme)
        let christmasActive = CatSettings.shared.effectiveChristmasActive
        for note in physics.musicNotes {
            let p = max(0, min(1, note.age / max(0.001, note.lifetime)))
            let fadeIn = min(1.0, p / 0.16)
            let fadeOut = p > 0.66 ? max(0, 1.0 - (p - 0.66) / 0.34) : 1.0
            let alpha = fadeIn * fadeOut * 0.94
            guard alpha > 0.01 else { continue }

            let noteScale: CGFloat = 0.78 + 0.28 * min(1.0, p / 0.25)
            let sway = sin(p * .pi * 2.6 + (note.isDoubleNote ? 1.2 : 0.0)) * 0.16
            let noteSeed = Int(abs(note.velocity.x * 137.0 + note.velocity.y * 53.0))

            ctx.saveGState()
            ctx.setAlpha(alpha)
            ctx.translateBy(x: note.position.x, y: note.position.y)
            ctx.rotate(by: sway)
            ctx.scaleBy(x: isFlipped ? -noteScale : noteScale, y: noteScale)

            let outlineRGBA = RGBA(0.08, 0.09, 0.11, 0.58)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)

            if christmasActive && (noteSeed % 3 == 0) {
                // Festive alternating warm-gold / ice-white 6-arm mini snowflake on every 3rd music note!
                let isWarmGold = ((noteSeed / 3) % 2 == 0)
                let flakeColor = isWarmGold ? RGBA.hex(0xF5D06B, 0.98) : RGBA.hex(0xEDF7FF, 0.98)
                let flakeOutline = isWarmGold ? RGBA.hex(0x5E3E0B, 0.56) : RGBA.hex(0x1C3448, 0.52)
                let armR: CGFloat = 5.4

                let flake = CGMutablePath()
                for arm in 0..<6 {
                    let ang = CGFloat(arm) * (.pi / 3.0)
                    let ca = cos(ang)
                    let sa = sin(ang)
                    flake.move(to: .zero)
                    flake.addLine(to: CGPoint(x: ca * armR, y: sa * armR))

                    let branchBaseX = ca * (armR * 0.58)
                    let branchBaseY = sa * (armR * 0.58)
                    let branchLen: CGFloat = 2.0
                    for bSign: CGFloat in [-1, 1] {
                        let bAng = ang + bSign * 0.62
                        flake.move(to: CGPoint(x: branchBaseX, y: branchBaseY))
                        flake.addLine(to: CGPoint(x: branchBaseX + cos(bAng) * branchLen, y: branchBaseY + sin(bAng) * branchLen))
                    }
                }

                flakeOutline.setStroke(in: ctx)
                ctx.setLineWidth(2.4)
                ctx.addPath(flake)
                ctx.strokePath()

                flakeColor.setStroke(in: ctx)
                ctx.setLineWidth(1.25)
                ctx.addPath(flake)
                ctx.strokePath()

                RGBA.white.withAlpha(0.95).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: -1.1, y: -1.1, width: 2.2, height: 2.2))

                ctx.restoreGState()
                continue
            }

            if note.isDoubleNote {
                // Vector beamed eighth-note pair (♫)
                let stems = CGMutablePath()
                stems.move(to: CGPoint(x: -2.2, y: 2.8))
                stems.addLine(to: CGPoint(x: -2.2, y: -5.4))
                stems.addLine(to: CGPoint(x: 4.8, y: -6.8))
                stems.addLine(to: CGPoint(x: 4.8, y: 1.4))

                outlineRGBA.setStroke(in: ctx)
                ctx.setLineWidth(3.0)
                ctx.addPath(stems)
                ctx.strokePath()

                primary.setStroke(in: ctx)
                ctx.setLineWidth(1.65)
                ctx.addPath(stems)
                ctx.strokePath()

                for (hx, hy): (CGFloat, CGFloat) in [(-4.1, 3.2), (2.9, 1.8)] {
                    ctx.saveGState()
                    ctx.translateBy(x: hx, y: hy)
                    ctx.rotate(by: -0.35)
                    let headRect = CGRect(x: -2.7, y: -1.9, width: 5.4, height: 3.8)
                    outlineRGBA.setFill(in: ctx)
                    ctx.fillEllipse(in: headRect.insetBy(dx: -0.7, dy: -0.7))
                    primary.setFill(in: ctx)
                    ctx.fillEllipse(in: headRect)
                    ctx.restoreGState()
                }
            } else {
                // Vector single eighth note (♪)
                let stem = CGMutablePath()
                stem.move(to: CGPoint(x: 0.6, y: 3.0))
                stem.addLine(to: CGPoint(x: 0.6, y: -6.2))
                stem.addQuadCurve(to: CGPoint(x: 5.2, y: -1.6), control: CGPoint(x: 5.4, y: -5.2))

                outlineRGBA.setStroke(in: ctx)
                ctx.setLineWidth(3.0)
                ctx.addPath(stem)
                ctx.strokePath()

                primary.setStroke(in: ctx)
                ctx.setLineWidth(1.7)
                ctx.addPath(stem)
                ctx.strokePath()

                ctx.saveGState()
                ctx.translateBy(x: -1.4, y: 3.4)
                ctx.rotate(by: -0.35)
                let headRect = CGRect(x: -2.9, y: -2.0, width: 5.8, height: 4.0)
                outlineRGBA.setFill(in: ctx)
                ctx.fillEllipse(in: headRect.insetBy(dx: -0.7, dy: -0.7))
                primary.setFill(in: ctx)
                ctx.fillEllipse(in: headRect)
                ctx.restoreGState()
            }

            ctx.restoreGState()
        }
    }

    // MARK: - Front-Facing Long-Cat Scruff-Drag Pose

    private static func drawScruffDragBuddy(
        in ctx: CGContext,
        seatX: CGFloat,
        physics: CatPhysics,
        coat: CatCoatTheme,
        eyeTheme: EyeColorTheme,
        scruff: CGFloat,
        isFlipped: Bool = false
    ) {
        let s = max(0, min(1, (scruff - 0.15) / 0.85))
        let stretch = s * s * (3.0 - 2.0 * s)

        let isSiamese = (coat == .siamese)
        let isExotic = (coat == .exoticMimi)
        let isChubby = (coat == .silverShaded)
        let isWuhua = (coat == .silverWuhua)
        let isNaonao = (coat == .tabbyNaonao)
        let isSlim = (coat == .tabbyMittens)
        let isYige = (coat == .chinchillaYige)
        let isDobby = (coat == .munchkinDobby)
        let isDatou = (coat == .goldenDatou)
        let isTagore = (coat == .ragdollTagore)
        let drawBlackRim = (coat == .classicBlack)

        // Coat-specific dangling Long-Cat proportions
        let headW: CGFloat
        let headH: CGFloat
        let waistW: CGFloat
        let bellyW: CGFloat
        let bodyLen: CGFloat
        switch coat {
        case .chinchillaYige:
            headW = 44.2; headH = 28.4; waistW = 40.5; bellyW = 44.5; bodyLen = 76.0 + stretch * 22.0
        case .munchkinDobby:
            headW = 40.2; headH = 28.8; waistW = 35.0; bellyW = 42.0; bodyLen = 84.0 + stretch * 28.0
        case .goldenDatou:
            headW = 46.8; headH = 31.2; waistW = 43.5; bellyW = 50.5; bodyLen = 72.0 + stretch * 19.0
        case .ragdollTagore:
            headW = 43.0; headH = 29.4; waistW = 37.5; bellyW = 43.0; bodyLen = 82.0 + stretch * 25.0
        case .exoticMimi:
            headW = 45.0; headH = 27.6; waistW = 39.2; bellyW = 46.2; bodyLen = 68.0 + stretch * 18.0
        case .silverShaded:
            headW = 42.0; headH = 31.0; waistW = 38.5; bellyW = 46.5; bodyLen = 74.0 + stretch * 22.0
        case .silverWuhua:
            headW = 40.5; headH = 30.5; waistW = 33.5; bellyW = 40.0; bodyLen = 80.0 + stretch * 28.0
        case .tabbyNaonao:
            headW = 33.8; headH = 27.4; waistW = 27.5; bellyW = 41.5; bodyLen = 82.0 + stretch * 28.0
        case .tabbyMittens:
            headW = 34.5; headH = 29.0; waistW = 24.5; bellyW = 29.5; bodyLen = 88.0 + stretch * 36.0
        case .siamese:
            headW = 36.5; headH = 29.0; waistW = 28.0; bellyW = 34.0; bodyLen = 84.0 + stretch * 28.0
        default:
            headW = 38.5; headH = 29.0; waistW = 32.0; bellyW = 38.5; bodyLen = 80.0 + stretch * 28.0
        }

        let swingAngle = max(-0.48, min(0.48, physics.scruffSwing.value * 1.15))
        let yStretch = 1.0 + max(-0.14, min(0.22, -physics.scruffSwingY.value * 0.14))
        let tailSwing = max(-1.2, min(1.2, physics.scruffTailSwing.value))
        let pivot = CGPoint(x: seatX, y: 88.0 - stretch * 10.0)
        let headY: CGFloat = 24.0
        let neckY: CGFloat = headY + headH * 0.78
        let rumpY: CGFloat = neckY + bodyLen

        // Build continuous Long-Cat head + elongated dangling torso path in pivot-local space
        let bodyPath = CGMutablePath()
        bodyPath.move(to: CGPoint(x: 0, y: headY - headH))
        // Right crown -> cheek
        bodyPath.addCurve(
            to: CGPoint(x: headW, y: headY + 4.0),
            control1: CGPoint(x: headW * (isExotic ? 0.76 : 0.68), y: headY - headH),
            control2: CGPoint(x: headW * 1.04, y: headY - headH * 0.38)
        )
        // Right cheek -> elongated waist -> rounded hanging belly/rump
        bodyPath.addCurve(
            to: CGPoint(x: bellyW, y: rumpY - 22.0),
            control1: CGPoint(x: waistW, y: neckY + bodyLen * 0.24),
            control2: CGPoint(x: bellyW * 1.06, y: rumpY - bodyLen * 0.44)
        )
        bodyPath.addCurve(
            to: CGPoint(x: 0, y: rumpY + 8.0),
            control1: CGPoint(x: bellyW * 0.94, y: rumpY + 4.0),
            control2: CGPoint(x: bellyW * 0.45, y: rumpY + 8.0)
        )
        // Left rump -> waist -> left cheek -> crown
        bodyPath.addCurve(
            to: CGPoint(x: -bellyW, y: rumpY - 22.0),
            control1: CGPoint(x: -bellyW * 0.45, y: rumpY + 8.0),
            control2: CGPoint(x: -bellyW * 0.94, y: rumpY + 4.0)
        )
        bodyPath.addCurve(
            to: CGPoint(x: -headW, y: headY + 4.0),
            control1: CGPoint(x: -bellyW * 1.06, y: rumpY - bodyLen * 0.44),
            control2: CGPoint(x: -waistW, y: neckY + bodyLen * 0.24)
        )
        bodyPath.addCurve(
            to: CGPoint(x: 0, y: headY - headH),
            control1: CGPoint(x: -headW * 1.04, y: headY - headH * 0.38),
            control2: CGPoint(x: -headW * (isExotic ? 0.76 : 0.68), y: headY - headH)
        )
        bodyPath.closeSubpath()

        // Dangling tail curve behind rump driven by scruffTailSwing + lazy sway
        let tWag = sin(physics.tailPhase * 1.1) * 5.0 + tailSwing * 30.0
        let tailRoot = CGPoint(x: (physics.mirrorTail ? -1.0 : 1.0) * 6.0, y: rumpY - 2.0)
        let tailC1 = CGPoint(x: tailRoot.x + tWag * 0.55, y: rumpY + 24.0)
        let tailC2 = CGPoint(x: tailRoot.x + tWag * 1.10 + (physics.mirrorTail ? -12.0 : 12.0), y: rumpY + 42.0)
        let tailTip = CGPoint(x: tailRoot.x + tWag * 1.35 + (physics.mirrorTail ? -8.0 : 8.0), y: rumpY + 54.0)
        let tailW: CGFloat
        switch coat {
        case .chinchillaYige: tailW = 15.6
        case .ragdollTagore:  tailW = 14.6
        case .goldenDatou:    tailW = 14.0
        case .exoticMimi:     tailW = 13.8
        case .silverShaded:   tailW = 12.5
        case .silverWuhua:    tailW = 11.0
        case .munchkinDobby:  tailW = 10.6
        case .tabbyNaonao:    tailW = 9.6
        case .siamese:        tailW = 9.2
        case .tabbyMittens:   tailW = 9.0
        default:              tailW = 10.8
        }

        // Dangling hind legs (Dobby has adorable mini stubby hind legs anchored at rumpY + 1.5 so tiny feet clearly dangle below rump!)
        let hindSpread: CGFloat = isDatou ? 23.0 : (isExotic ? 22.0 : (isChubby || isYige ? 21.0 : (isTagore ? 19.5 : (isDobby ? 17.5 : (isSlim ? 14.5 : (isNaonao ? 16.5 : (isSiamese ? 15.5 : 18.0)))))))
        let hindTopY: CGFloat = isDobby ? (rumpY + 1.5) : (rumpY - 4.0)
        let hindLen: CGFloat = isDobby
            ? (13.0 + stretch * 3.5)
            : ((isSlim ? 30.0 : (isExotic ? 19.5 : (isDatou ? 21.0 : (isChubby ? 22.0 : (isNaonao ? 26.0 : 25.0))))) + stretch * (isExotic ? 5.5 : 8.0))
        let hindW: CGFloat = isExotic ? 17.6 : (isDatou ? 17.2 : (isYige ? 16.2 : (isChubby ? 15.5 : (isDobby ? 13.6 : (isTagore ? 14.2 : (isNaonao ? 10.8 : (isSlim ? 11.8 : 13.5)))))))
        let hindSway = swingAngle * 14.0

        // Dangling front arms hanging softly down-inward over chest (Dobby has adorable mini stubby dwarf arms!)
        let armSpread: CGFloat = isDatou ? 28.5 : (isExotic ? 27.5 : (isYige ? 26.8 : (isChubby ? 26.0 : (isTagore ? 24.5 : (isDobby ? 22.5 : ((isSlim || isNaonao) ? 19.0 : (isSiamese ? 20.5 : 23.0)))))))
        let armStartY: CGFloat = neckY + 12.0
        let armLen: CGFloat = isDobby
            ? (18.5 + stretch * 3.0)
            : ((isSlim ? 42.0 : (isExotic ? 28.0 : (isDatou ? 30.0 : (isChubby ? 32.0 : (isNaonao ? 36.0 : 36.0))))) + stretch * (isExotic ? 4.5 : 6.0))
        let armSway = swingAngle * 18.0

        ctx.saveGState()
        ctx.translateBy(x: pivot.x, y: pivot.y)
        ctx.rotate(by: swingAngle)
        ctx.scaleBy(x: 1.0 / sqrt(yStretch), y: yStretch)

        // Subtle scruff pinch dimple at top of neck
        let earFold = 0.42 + 0.34 * stretch

        // Pass 1: Classic Black crisp outer white rim (zero internal seams!)
        if drawBlackRim {
            ctx.saveGState()
            blackOutlineRGBA.setStroke(in: ctx)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)

            // Tail rim
            ctx.setLineWidth(tailW + blackOutlineWidth * 2.0)
            ctx.move(to: tailRoot)
            ctx.addCurve(to: tailTip, control1: tailC1, control2: tailC2)
            ctx.strokePath()

            // Hind legs rim
            ctx.setLineWidth(hindW + blackOutlineWidth * 2.0)
            for sign: CGFloat in [-1, 1] {
                let topPt = CGPoint(x: sign * hindSpread, y: rumpY - 4.0)
                let botPt = CGPoint(x: sign * (hindSpread + 2.0) + hindSway, y: rumpY + hindLen)
                ctx.move(to: topPt)
                ctx.addQuadCurve(to: botPt, control: CGPoint(x: sign * (hindSpread + 1.5) + hindSway * 0.4, y: rumpY + hindLen * 0.5))
            }
            ctx.strokePath()

            // Ears rim
            ctx.saveGState()
            ctx.translateBy(x: 0, y: headY)
            drawEar3D(in: ctx, isLeft: true, yawRad: 0, pitchRad: 0.08, fold: earFold, twitch: 0, coat: coat, outlineOnly: true)
            drawEar3D(in: ctx, isLeft: false, yawRad: 0, pitchRad: 0.08, fold: earFold, twitch: 0, coat: coat, outlineOnly: true)
            ctx.restoreGState()

            // Body rim
            ctx.setLineWidth(blackOutlineWidth * 2.0)
            ctx.addPath(bodyPath)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // 1. Dangling Tail
        ctx.saveGState()
        let scruffTailCol: RGBA = isTagore ? RGBA.hex(0x251B16) : earTailRGBA(coat)
        scruffTailCol.setStroke(in: ctx)
        ctx.setLineWidth(tailW)
        ctx.setLineCap(.round)
        ctx.move(to: tailRoot)
        ctx.addCurve(to: tailTip, control1: tailC1, control2: tailC2)
        let scruffTailLine = (isExotic || isNaonao || isSlim || isDobby || isYige || isDatou || isTagore) ? ctx.path : nil
        ctx.strokePath()
        if let scruffTailLine {
            ctx.saveGState()
            ctx.addPath(scruffTailLine.copy(strokingWithWidth: tailW, lineCap: .round, lineJoin: .round, miterLimit: 10))
            ctx.clip()
            if isExotic || isNaonao || isSlim || isDobby {
                (isDobby ? RGBA.hex(0x45423E, 0.86) : RGBA.hex(0x1E1915, 0.88)).setStroke(in: ctx)
                ctx.setLineWidth(isExotic ? 4.2 : 3.5)
                ctx.setLineCap(.butt)
                let rings = isExotic ? exoticMimiTailRings : (isNaonao ? naonaoTailRings : (isDobby ? dobbyTailRings : tabbyTailRings))
                for t in rings {
                    let u = 1.0 - t
                    let p = CGPoint(
                        x: u*u*u*tailRoot.x + 3*u*u*t*tailC1.x + 3*u*t*t*tailC2.x + t*t*t*tailTip.x,
                        y: u*u*u*tailRoot.y + 3*u*u*t*tailC1.y + 3*u*t*t*tailC2.y + t*t*t*tailTip.y
                    )
                    let dx = 3*u*u*(tailC1.x-tailRoot.x) + 6*u*t*(tailC2.x-tailC1.x) + 3*t*t*(tailTip.x-tailC2.x)
                    let dy = 3*u*u*(tailC1.y-tailRoot.y) + 6*u*t*(tailC2.y-tailC1.y) + 3*t*t*(tailTip.y-tailC2.y)
                    let len = max(0.001, hypot(dx, dy))
                    let nx = -dy / len * 9.0, ny = dx / len * 9.0
                    ctx.move(to: CGPoint(x: p.x + nx, y: p.y + ny))
                    ctx.addLine(to: CGPoint(x: p.x - nx, y: p.y - ny))
                    ctx.strokePath()
                }
            } else if isYige {
                // Ringless Persian plume smoky silver tip (#8C94A0)
                drawRadialGlow(in: ctx, center: tailTip, radius: tailW * 1.15, color: RGBA.hex(0x8C94A0, 0.72))
            }
            let tipFill: RGBA
            let tipScale: CGFloat
            if isYige {
                tipFill = RGBA.hex(0x8C94A0, 0.68); tipScale = 0.64
            } else if isDatou {
                tipFill = RGBA.hex(0x1B1714, 0.98); tipScale = 0.66
            } else if isTagore {
                tipFill = RGBA.hex(0x16110F, 0.96); tipScale = 0.65
            } else if isDobby {
                tipFill = RGBA.hex(0x3B3732, 0.90); tipScale = 0.62
            } else {
                tipFill = RGBA.hex(0x1E1915, 0.94); tipScale = 0.62
            }
            tipFill.setFill(in: ctx)
            let capR = tailW * tipScale
            ctx.fillEllipse(in: CGRect(x: tailTip.x - capR, y: tailTip.y - capR, width: capR * 2, height: capR * 2))
            ctx.restoreGState()
        }
        ctx.restoreGState()

        // 2. Dangling Hind Legs + Cute Coat-Accurate Toe Beans
        for sign: CGFloat in [-1, 1] {
            let topPt = CGPoint(x: sign * hindSpread, y: hindTopY)
            let botPt = CGPoint(x: sign * (hindSpread + (isDobby ? 1.0 : 2.0)) + hindSway, y: hindTopY + hindLen)
            let midPt = CGPoint(x: sign * (hindSpread + 1.2) + hindSway * 0.4, y: hindTopY + hindLen * 0.5)
            ctx.saveGState()
            (isSiamese ? siamesePointRGBA : limbRGBA(coat)).setStroke(in: ctx)
            ctx.setLineWidth(hindW)
            ctx.setLineCap(.round)
            ctx.move(to: topPt)
            ctx.addQuadCurve(to: botPt, control: midPt)
            ctx.strokePath()

            // Paw tip cuff + toe beans
            let pawR = hindW * 0.54
            let pawRect = CGRect(x: botPt.x - pawR, y: botPt.y - pawR * 0.85, width: pawR * 2, height: pawR * 1.7)
            pawRGBA(coat).setFill(in: ctx)
            ctx.fillEllipse(in: pawRect)
            if coat != .classicBlack && coat != .siamese {
                let padCol: RGBA
                if isExotic || isDatou {
                    padCol = RGBA.hex(0x2D231D, 0.88)
                } else if isDobby {
                    padCol = RGBA.hex(0x2B211C, 0.90)
                } else if isYige {
                    padCol = RGBA.hex(0xC67E86, 0.94)
                } else if isTagore {
                    padCol = RGBA.hex(0xF0A3B0, 0.94)
                } else {
                    padCol = RGBA.hex(0xE8A2AB, 0.82)
                }
                let palmRect = CGRect(x: botPt.x - 2.4, y: botPt.y - 0.8, width: 4.8, height: 3.4)
                if isYige {
                    RGBA.hex(0x303336, 0.88).setFill(in: ctx)
                    ctx.fillEllipse(in: palmRect.insetBy(dx: -0.7, dy: -0.6))
                    for dx: CGFloat in [-3.1, 0, 3.1] {
                        ctx.fillEllipse(in: CGRect(x: botPt.x + dx - 1.5, y: botPt.y - 4.0, width: 3.0, height: 2.8))
                    }
                }
                padCol.setFill(in: ctx)
                ctx.fillEllipse(in: palmRect)
                for dx: CGFloat in [-3.1, 0, 3.1] {
                    ctx.fillEllipse(in: CGRect(x: botPt.x + dx - 1.1, y: botPt.y - 3.6, width: 2.2, height: 2.0))
                }
            }
            ctx.restoreGState()
        }

        // 3. Ears (slightly flattened back from scruff pickup!)
        ctx.saveGState()
        ctx.translateBy(x: 0, y: headY)
        drawEar3D(in: ctx, isLeft: true, yawRad: 0, pitchRad: 0.08, fold: earFold, twitch: 0, coat: coat)
        drawEar3D(in: ctx, isLeft: false, yawRad: 0, pitchRad: 0.08, fold: earFold, twitch: 0, coat: coat)
        ctx.restoreGState()

        // 4. Long-Cat Torso & Head Fill + Coat Markings
        ctx.saveGState()
        ctx.addPath(bodyPath)
        ctx.clip()

        if coat == .siamese {
            if let grad = siameseBodyGradient {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: 0, y: headY - headH),
                    end: CGPoint(x: 0, y: rumpY + 8.0),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
            }
            ctx.saveGState()
            ctx.translateBy(x: 0, y: headY + 3.0)
            ctx.scaleBy(x: 1.18, y: 0.86)
            if let maskGrad = siameseMaskGradient {
                ctx.drawRadialGradient(maskGrad, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 28.0, options: [.drawsBeforeStartLocation])
            }
            ctx.restoreGState()
        } else if (coat == .silverWuhua || coat == .silverShaded),
                  let grad = (coat == .silverWuhua ? wuhuaBodyGradient : silverShadedBodyGradient) {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: 0, y: headY - headH),
                end: CGPoint(x: 0, y: rumpY + 8.0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            // Soft snow-cream belly glow on Wuhua / Milkee
            RGBA.hex(0xFAF9F6, isWuhua ? 0.85 : 0.72).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -bellyW * 0.62, y: neckY + 8.0, width: bellyW * 1.24, height: bodyLen * 0.82))
        } else if (coat == .exoticMimi || coat == .tabbyNaonao || isYige || isDobby || isDatou || isTagore),
                  let grad = { () -> CGGradient? in
                      switch coat {
                      case .exoticMimi:     return exoticMimiBodyGradient
                      case .tabbyNaonao:    return tabbyNaonaoBodyGradient
                      case .chinchillaYige: return chinchillaYigeBodyGradient
                      case .munchkinDobby:  return munchkinDobbyBodyGradient
                      case .goldenDatou:    return goldenDatouBodyGradient
                      case .ragdollTagore:  return ragdollTagoreBodyGradient
                      default:              return nil
                      }
                  }() {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: 0, y: headY - headH),
                end: CGPoint(x: 0, y: rumpY + 8.0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        } else {
            bodyRGBA(coat).setFill(in: ctx)
            ctx.fill(CGRect(x: -60, y: -40, width: 120, height: rumpY + 60))
        }

        // Coat-specific chest/belly markings so every coat stays unmistakably recognizable while dangling!
        if coat == .tabbyMittens {
            // White chest bib + dark mackerel side stripes along the noodle body
            RGBA.hex(0xF6F5F1, 0.92).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -14.0, y: neckY - 2.0, width: 28.0, height: 34.0))
            RGBA.hex(0x1D1B19, 0.78).setStroke(in: ctx)
            ctx.setLineWidth(3.2)
            ctx.setLineCap(.round)
            for idx in 0..<5 {
                let sy = neckY + 18.0 + CGFloat(idx) * (bodyLen * 0.16)
                for sign: CGFloat in [-1, 1] {
                    ctx.move(to: CGPoint(x: sign * bellyW, y: sy))
                    ctx.addQuadCurve(to: CGPoint(x: sign * 11.0, y: sy + 5.0), control: CGPoint(x: sign * 24.0, y: sy - 2.0))
                }
            }
            ctx.strokePath()
        } else if coat == .tabbyNaonao {
            // Naonao Photo 1 signature: warm apricot-gold flank fur (#D89A58) bordering a full snow-white chest & belly band + dark tabby stripes!
            RGBA.hex(0xD89A58, 0.62).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -bellyW * 0.78, y: neckY + 2.0, width: bellyW * 1.56, height: bodyLen * 0.88))
            RGBA.hex(0xFAF9F5, 0.96).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -bellyW * 0.50, y: neckY - 8.0, width: bellyW * 1.00, height: bodyLen * 0.94))
            // Symmetrical white muzzle & straight white nose-bridge flame on head
            ctx.fillEllipse(in: CGRect(x: -15.5, y: headY + 4.5, width: 31.0, height: 15.5))
            ctx.fillEllipse(in: CGRect(x: -2.0, y: headY - 4.0, width: 4.0, height: 11.0))
            RGBA.hex(0x1E1A16, 0.82).setStroke(in: ctx)
            ctx.setLineWidth(3.1)
            ctx.setLineCap(.round)
            for idx in 0..<5 {
                let sy = neckY + 16.0 + CGFloat(idx) * (bodyLen * 0.16)
                for sign: CGFloat in [-1, 1] {
                    ctx.move(to: CGPoint(x: sign * bellyW, y: sy))
                    ctx.addQuadCurve(to: CGPoint(x: sign * (bellyW * 0.52), y: sy + 4.5), control: CGPoint(x: sign * (bellyW * 0.76), y: sy - 1.5))
                }
            }
            ctx.strokePath()
            // Crisp forehead M stripes
            ctx.setLineWidth(2.2)
            for dx: CGFloat in [-8.5, 0.0, 8.5] {
                ctx.move(to: CGPoint(x: dx, y: headY - headH + 4.5))
                ctx.addLine(to: CGPoint(x: dx * 0.72, y: headY - 10.5))
            }
            ctx.strokePath()
        } else if coat == .exoticMimi {
            // Mimi's warm sandy chest ruff, double bold dark necklace bands, flank stripes & forehead M!
            RGBA.hex(0xB59B7E, 0.50).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -bellyW * 0.56, y: neckY + 4.0, width: bellyW * 1.12, height: bodyLen * 0.76))
            RGBA.hex(0x211B17, 0.84).setStroke(in: ctx)
            ctx.setLineWidth(3.3)
            ctx.setLineCap(.round)
            for nyOff: CGFloat in [6.0, 16.5] {
                ctx.move(to: CGPoint(x: -26.0, y: neckY + nyOff))
                ctx.addQuadCurve(to: CGPoint(x: 26.0, y: neckY + nyOff), control: CGPoint(x: 0, y: neckY + nyOff + 6.5))
            }
            for idx in 0..<4 {
                let sy = neckY + 26.0 + CGFloat(idx) * (bodyLen * 0.17)
                for sign: CGFloat in [-1, 1] {
                    ctx.move(to: CGPoint(x: sign * bellyW, y: sy))
                    ctx.addQuadCurve(to: CGPoint(x: sign * 18.0, y: sy + 4.5), control: CGPoint(x: sign * 32.0, y: sy - 1.5))
                }
            }
            ctx.strokePath()
            ctx.setLineWidth(2.5)
            for dx: CGFloat in [-14.0, -7.0, 0.0, 7.0, 14.0] {
                ctx.move(to: CGPoint(x: dx, y: headY - headH + 4.0))
                ctx.addLine(to: CGPoint(x: dx * 0.78, y: headY - 11.0))
            }
            ctx.strokePath()
            // Plump snow-white chin puff & cream peanut whisker pads
            RGBA.hex(0xF9F7F2, 0.96).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -10.5, y: headY + 9.5, width: 21.0, height: 9.2))
            RGBA.hex(0xF2EDE3, 0.94).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -12.5, y: headY + 4.2, width: 12.0, height: 7.2))
            ctx.fillEllipse(in: CGRect(x: 0.5, y: headY + 4.2, width: 12.0, height: 7.2))
        } else if coat == .shorthair {
            RGBA.hex(0xF4F2EC, 0.88).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -bellyW * 0.58, y: neckY + 4.0, width: bellyW * 1.16, height: bodyLen * 0.78))
            RGBA.hex(0x5A5F62, 0.45).setStroke(in: ctx)
            ctx.setLineWidth(2.8)
            ctx.setLineCap(.round)
            for idx in 0..<4 {
                let sy = neckY + 18.0 + CGFloat(idx) * (bodyLen * 0.18)
                for sign: CGFloat in [-1, 1] {
                    ctx.move(to: CGPoint(x: sign * bellyW, y: sy))
                    ctx.addLine(to: CGPoint(x: sign * (bellyW * 0.56), y: sy + 4.0))
                }
            }
            ctx.strokePath()
        } else if coat == .orangeWhite {
            // Warm ginger crown cap & side saddle patches over cream-white belly
            RGBA.hex(0xD8AA73, 0.92).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -headW * 0.95, y: headY - headH - 6.0, width: headW * 1.9, height: headH * 0.92))
            for sign: CGFloat in [-1, 1] {
                ctx.fillEllipse(in: CGRect(x: sign > 0 ? bellyW * 0.45 : -bellyW * 1.15, y: neckY + 14.0, width: bellyW * 0.72, height: bodyLen * 0.56))
            }
        } else if coat == .silverWuhua {
            // Wuhua's signature soft silver-mist crown & delicate forehead M-stripes
            RGBA.hex(0x8D939C, 0.36).setStroke(in: ctx)
            ctx.setLineWidth(1.8)
            ctx.setLineCap(.round)
            for dx: CGFloat in [-8.0, 0.0, 8.0] {
                ctx.move(to: CGPoint(x: dx, y: headY - headH + 5.0))
                ctx.addLine(to: CGPoint(x: dx * 0.7, y: headY - 11.0))
            }
            ctx.strokePath()
        } else if coat == .chinchillaYige {
            // Cool frosted silver-white belly & lion's ruff + smoky nasal bridge + #E2E6EB peanut muzzle pads!
            RGBA.hex(0xF2F5F8, 0.94).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -bellyW * 0.70, y: neckY + 2.0, width: bellyW * 1.40, height: bodyLen * 0.86))
            RGBA.hex(0xA6AEBA, 0.56).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -5.2, y: headY - 5.5, width: 10.4, height: 12.0))
            RGBA.hex(0xE2E6EB, 0.92).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -13.5, y: headY + 5.0, width: 13.0, height: 8.2))
            ctx.fillEllipse(in: CGRect(x: 0.5, y: headY + 5.0, width: 13.0, height: 8.2))
            RGBA.hex(0xC6CDD6, 0.64).setStroke(in: ctx)
            ctx.setLineWidth(1.5)
            ctx.setLineCap(.round)
            for dx: CGFloat in [-14.0, 0.0, 14.0] {
                ctx.move(to: CGPoint(x: dx - 4.5, y: neckY + 9.0))
                ctx.addLine(to: CGPoint(x: dx, y: neckY + 14.5))
                ctx.addLine(to: CGPoint(x: dx + 4.5, y: neckY + 9.0))
            }
            ctx.strokePath()
        } else if coat == .munchkinDobby {
            // Dobby's snow-white chest bib/belly, smoky-brown flank stripes, warm sandy nose bridge & 5-stroke forehead M!
            RGBA.hex(0xF7F6F2, 0.96).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -bellyW * 0.52, y: neckY - 4.0, width: bellyW * 1.04, height: bodyLen * 0.92))
            ctx.fillEllipse(in: CGRect(x: -15.5, y: headY + 5.2, width: 31.0, height: 15.5))
            RGBA.hex(0xCBB9A1, 0.62).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -4.8, y: headY - 6.0, width: 9.6, height: 12.2))
            RGBA.hex(0x524D47, 0.78).setStroke(in: ctx)
            ctx.setLineWidth(3.0)
            ctx.setLineCap(.round)
            for idx in 0..<5 {
                let sy = neckY + 14.0 + CGFloat(idx) * (bodyLen * 0.16)
                for sign: CGFloat in [-1, 1] {
                    ctx.move(to: CGPoint(x: sign * bellyW, y: sy))
                    ctx.addQuadCurve(to: CGPoint(x: sign * (bellyW * 0.54), y: sy + 4.0), control: CGPoint(x: sign * (bellyW * 0.78), y: sy - 1.5))
                }
            }
            ctx.strokePath()
            RGBA.hex(0x45423E, 0.86).setStroke(in: ctx)
            ctx.setLineWidth(2.1)
            for dx: CGFloat in [-12.0, -6.0, 0.0, 6.0, 12.0] {
                ctx.move(to: CGPoint(x: dx, y: headY - headH + 4.2))
                ctx.addLine(to: CGPoint(x: dx * 0.78, y: headY - 10.8))
            }
            ctx.strokePath()
        } else if coat == .goldenDatou {
            // Datou's plush vanilla-cream lower cheeks, double chin & chonky cream belly + soft golden-tipped crown!
            RGBA.hex(0xFBF8F1, 0.94).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -bellyW * 0.66, y: neckY + 2.0, width: bellyW * 1.32, height: bodyLen * 0.88))
            ctx.fillEllipse(in: CGRect(x: -headW * 0.76, y: headY + 3.5, width: headW * 1.52, height: 26.0))
            RGBA.hex(0x8D7050, 0.24).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -24.0, y: headY - headH, width: 48.0, height: 15.0))
        } else if coat == .ragdollTagore {
            // Tagore: roasted walnut/seal-brown shoulders & flanks + lush snow-white heart-shaped ruff + oat-cream crown rim + velvety charcoal-seal mask + white brow wisp + pure snow-white chin!
            RGBA.hex(0x6B523F, 0.92).setFill(in: ctx)
            ctx.fill(CGRect(x: -bellyW - 6, y: neckY - 4, width: (bellyW + 6) * 2, height: bodyLen + 20))
            RGBA.hex(0xFAF9F6, 0.98).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -bellyW * 0.56, y: neckY - 6.0, width: bellyW * 1.12, height: bodyLen * 0.92))
            // Oat-cream crown rim left at top so dark seal ears pop cleanly
            RGBA.hex(0xC8B9A6, 0.96).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -headW * 0.95, y: headY - headH - 4.0, width: headW * 1.90, height: 18.0))
            // Layered charcoal-seal mask (#7D6552 -> #3A2A22 -> #181514)
            RGBA.hex(0x7D6552, 0.92).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -headW * 0.84, y: headY - 19.0, width: headW * 1.68, height: 39.0))
            RGBA.hex(0x3A2A22, 0.94).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -headW * 0.68, y: headY - 16.5, width: headW * 1.36, height: 32.5))
            RGBA.hex(0x181514, 0.95).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -headW * 0.52, y: headY - 13.5, width: headW * 1.04, height: 25.0))
            // Signature tiny vertical white brow wisp
            RGBA.hex(0xFAF9F6, 0.96).setStroke(in: ctx)
            ctx.setLineWidth(2.0)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: 0, y: headY - 14.5))
            ctx.addLine(to: CGPoint(x: 0, y: headY - 6.8))
            ctx.strokePath()
            // Pure snow-white chin joining into snow-white chest ruff!
            RGBA.hex(0xFAF9F6, 0.98).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -14.0, y: headY + 11.5, width: 28.0, height: 15.0))
        }
        ctx.restoreGState()

        // Plush contour rim on light, golden, pewter & seal-point coats
        if coat == .siamese || coat == .silverShaded || coat == .silverWuhua || coat == .exoticMimi || isYige || isDobby || isDatou || isTagore {
            let rimCol: RGBA
            switch coat {
            case .siamese:        rimCol = siameseOutlineRGBA
            case .exoticMimi:     rimCol = RGBA.hex(0x4A3C2F, 0.44)
            case .silverWuhua:    rimCol = RGBA.hex(0x9EA4AE, 0.48)
            case .chinchillaYige: rimCol = RGBA.hex(0x9099A6, 0.48)
            case .munchkinDobby:  rimCol = RGBA.hex(0x524D47, 0.46)
            case .goldenDatou:    rimCol = RGBA.hex(0x8D7050, 0.48)
            case .ragdollTagore:  rimCol = RGBA.hex(0x463326, 0.50)
            default:              rimCol = RGBA.hex(0x888F98, 0.46)
            }
            rimCol.setStroke(in: ctx)
            ctx.setLineWidth(1.05)
            ctx.addPath(bodyPath)
            ctx.strokePath()
        }

        // 4b. Wearable Neck Accessory while dangling!
        if physics.assignedAccessory != .none {
            drawAccessoryGraphic(
                in: ctx,
                accessory: physics.assignedAccessory,
                center: CGPoint(x: 0, y: neckY + 1.5),
                neckHalfW: waistW + 2.5,
                tilt: 0,
                sway: swingAngle * 0.45,
                jiggleY: 0,
                tailScaleY: 0.86,
                isFlipped: isFlipped
            )
        }

        // 5. Dangling Front Arms (hanging helplessly down in front of chest!)
        let armW: CGFloat = isExotic ? 18.6 : (isDatou ? 17.6 : (isYige ? 16.4 : (isChubby ? 15.0 : (isDobby ? 14.6 : (isTagore ? 14.6 : (isNaonao ? 10.6 : (isSlim ? 11.5 : 13.0)))))))
        for sign: CGFloat in [-1, 1] {
            let sPt = CGPoint(x: sign * armSpread, y: armStartY)
            let ePt = CGPoint(x: sign * (armSpread * 0.58) + armSway, y: armStartY + armLen)
            let cPt = CGPoint(x: sign * (armSpread * 0.85) + armSway * 0.45, y: armStartY + armLen * 0.52)
            drawLimb(
                in: ctx,
                start: sPt,
                control: cPt,
                end: ePt,
                startWidth: armW,
                endWidth: armW * (isExotic ? 0.90 : 0.82),
                outlineOnLeftSide: sign > 0,
                outlineAlpha: 0.72,
                coat: coat
            )
        }

        // 6. Front-Facing Expressive Face (Wide-Eyed Surprised OR @ @ Shake-Dizzy Spiral Eyes!)
        let scruffDizzy = max(0, min(1, physics.scruffDizzyIntensity.value))
        let eyeRGBA = eyePrimaryRGBA(eyeTheme)
        let eyeSpread: CGFloat = isExotic ? 16.2 : (isWuhua ? 15.6 : (isNaonao ? 13.0 : 14.0))
        let eyeY = headY - 1.5

        for isLeft in [true, false] {
            let sign: CGFloat = isLeft ? -1.0 : 1.0
            ctx.saveGState()
            ctx.translateBy(x: sign * eyeSpread, y: eyeY)

            if scruffDizzy > 0.12 {
                // Spinning @ @ spiral eyes!
                let dRx: CGFloat = isExotic ? 8.2 : (isNaonao ? 9.4 : 10.5)
                let dRy: CGFloat = isExotic ? 7.8 : (isNaonao ? 9.0 : 10.0)
                let dMaxR: CGFloat = isExotic ? 5.8 : (isNaonao ? 6.8 : 7.8)
                ctx.setFillColor(red: 0.98, green: 0.98, blue: 0.96, alpha: 0.95)
                ctx.fillEllipse(in: CGRect(x: -dRx, y: -dRy, width: dRx * 2.0, height: dRy * 2.0))
                ctx.setStrokeColor(red: 0.14, green: 0.14, blue: 0.18, alpha: 0.95)
                ctx.setLineWidth(isExotic ? 1.55 : 1.8)
                ctx.setLineCap(.round)
                let spiral = CGMutablePath()
                let spin = physics.dizzyPhase * (isLeft ? 1.0 : -1.0)
                for step in 0...40 {
                    let t = CGFloat(step) / 40.0
                    let theta = spin + t * .pi * 5.2
                    let rad = (isExotic ? 0.8 : 1.0) + t * dMaxR
                    let px = cos(theta) * rad
                    let py = sin(theta) * rad
                    if step == 0 { spiral.move(to: CGPoint(x: px, y: py)) }
                    else { spiral.addLine(to: CGPoint(x: px, y: py)) }
                }
                ctx.addPath(spiral)
                ctx.strokePath()
            } else {
                // Adorable wide-eyed dangling cat eyes!
                let rx: CGFloat = isExotic ? 7.8 : (isNaonao ? 9.4 : 10.2)
                let ry: CGFloat = isExotic ? 8.0 : (isNaonao ? 9.7 : 10.6)
                let eyeRect = CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)
                if isCustomHomeCat(coat) {
                    (isYige ? RGBA.hex(0x141617, 0.96) : RGBA.hex(0x1B1D1E, 0.88)).setFill(in: ctx)
                    ctx.fillEllipse(in: eyeRect.insetBy(dx: isYige ? -1.45 : -1.2, dy: isYige ? -1.35 : -1.1))
                }
                if let irisSprite = cachedIrisSprite(for: eyeTheme) {
                    ctx.saveGState()
                    ctx.addEllipse(in: eyeRect)
                    ctx.clip()
                    ctx.translateBy(x: -rx, y: ry)
                    ctx.scaleBy(x: 1.0, y: -1.0)
                    ctx.draw(irisSprite, in: CGRect(x: 0, y: 0, width: rx * 2.0, height: ry * 2.0))
                    ctx.restoreGState()
                } else {
                    eyeRGBA.setFill(in: ctx)
                    ctx.fillEllipse(in: eyeRect)
                }

                catBlackRGBA.setFill(in: ctx)
                if isYige {
                    // Slender vertical Persian emerald pupil so luminous ice-emerald iris shines!
                    ctx.fillEllipse(in: CGRect(x: -2.9, y: -6.4, width: 5.8, height: 12.8))
                } else {
                    let pupilR: CGFloat = isWuhua ? 7.6 : (isExotic ? 5.0 : (isNaonao ? 6.2 : 6.4))
                    ctx.fillEllipse(in: CGRect(x: -pupilR, y: -pupilR, width: pupilR * 2, height: pupilR * 2))
                }

                let glintScale: CGFloat = isExotic ? 0.74 : (isNaonao ? 0.92 : 1.0)
                ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.95)
                ctx.fillEllipse(in: CGRect(x: -4.2 * glintScale, y: -4.8 * glintScale, width: 3.8 * glintScale, height: 3.8 * glintScale))
                ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.68)
                ctx.fillEllipse(in: CGRect(x: 1.8 * glintScale, y: 1.8 * glintScale, width: 2.0 * glintScale, height: 2.0 * glintScale))
            }
            ctx.restoreGState()
        }

        // Cute nose + mouth
        let noseColor: RGBA
        switch coat {
        case .classicBlack, .siamese: noseColor = RGBA(0.16, 0.11, 0.10, 0.95)
        case .ragdollTagore:          noseColor = RGBA.hex(0x161515)
        case .exoticMimi:             noseColor = RGBA.hex(0x7A493A)
        case .tabbyNaonao:            noseColor = RGBA.hex(0xF598A6)
        case .silverWuhua:            noseColor = RGBA.hex(0xE48B86)
        case .chinchillaYige:         noseColor = RGBA.hex(0xD47E7A)
        case .munchkinDobby:          noseColor = RGBA.hex(0xD98A82)
        case .goldenDatou:            noseColor = RGBA.hex(0xE9939B)
        default:                      noseColor = RGBA.hex(0xD4838C)
        }
        let noseY = headY + (isExotic ? 3.2 : (isYige ? 5.0 : 7.2))
        if isNaonao {
            RGBA.hex(0xF7B2BE, 0.38).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -6.8, y: noseY - 3.6, width: 13.6, height: 8.8))
        }
        let noseHalfW: CGFloat = isExotic ? 3.2 : (isNaonao ? 3.9 : (isYige ? 3.0 : 2.5))
        let nosePath = CGMutablePath()
        if isNaonao {
            nosePath.move(to: CGPoint(x: -noseHalfW, y: noseY - 1.3))
            nosePath.addQuadCurve(to: CGPoint(x: noseHalfW, y: noseY - 1.3), control: CGPoint(x: 0, y: noseY - 2.3))
            nosePath.addQuadCurve(to: CGPoint(x: 0, y: noseY + 2.5), control: CGPoint(x: noseHalfW * 0.72, y: noseY + 1.4))
            nosePath.addQuadCurve(to: CGPoint(x: -noseHalfW, y: noseY - 1.3), control: CGPoint(x: -noseHalfW * 0.72, y: noseY + 1.4))
        } else {
            nosePath.move(to: CGPoint(x: -noseHalfW, y: noseY - 1.2))
            nosePath.addLine(to: CGPoint(x: noseHalfW, y: noseY - 1.2))
            nosePath.addLine(to: CGPoint(x: 0, y: noseY + 1.8))
        }
        nosePath.closeSubpath()
        noseColor.setFill(in: ctx)
        ctx.addPath(nosePath)
        ctx.fillPath()
        if isNaonao {
            RGBA.hex(0xC46E7B, 0.86).setStroke(in: ctx)
            ctx.setLineWidth(0.90)
            ctx.addPath(nosePath)
            ctx.strokePath()
        } else if isYige || isDobby {
            (isYige ? RGBA.hex(0x1D1F21, 0.94) : RGBA.hex(0x221F1E, 0.90)).setStroke(in: ctx)
            ctx.setLineWidth(isYige ? 1.15 : 0.95)
            ctx.addPath(nosePath)
            ctx.strokePath()
        } else if isDatou {
            RGBA.hex(0x4A3931, 0.94).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -2.6, y: noseY - 1.9, width: 2.0, height: 2.0))
        } else if isTagore {
            RGBA.hex(0x3E3D3F, 0.86).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -1.6, y: noseY - 1.0, width: 3.0, height: 1.0))
        }

        if scruffDizzy > 0.12 {
            // Wobbly little dizzy 'o' mouth
            RGBA.hex(0xD66E7C, 0.90).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -3.2, y: noseY + 3.2, width: 6.4, height: 5.2))
        } else if isExotic || isYige {
            (isYige ? RGBA.hex(0x1D1F21, 0.88) : RGBA.hex(0x2A221D, 0.88)).setStroke(in: ctx)
            ctx.setLineWidth(1.35)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: 0, y: noseY + 1.8))
            ctx.addLine(to: CGPoint(x: 0, y: noseY + 4.2))
            ctx.move(to: CGPoint(x: -6.2, y: noseY + 9.0))
            ctx.addQuadCurve(to: CGPoint(x: 0, y: noseY + 4.2), control: CGPoint(x: -2.8, y: noseY + 5.2))
            ctx.addQuadCurve(to: CGPoint(x: 6.2, y: noseY + 9.0), control: CGPoint(x: 2.8, y: noseY + 5.2))
            ctx.strokePath()
        } else {
            let mouthCol: RGBA = (coat == .classicBlack) ? RGBA(0.75, 0.78, 0.80, 0.65) : RGBA.hex(0x464240, 0.76)
            mouthCol.setStroke(in: ctx)
            ctx.setLineWidth(1.15)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: -4.4, y: noseY + 4.8))
            ctx.addQuadCurve(to: CGPoint(x: 0, y: noseY + 3.6), control: CGPoint(x: -2.2, y: noseY + 6.4))
            ctx.addQuadCurve(to: CGPoint(x: 4.4, y: noseY + 4.8), control: CGPoint(x: 2.2, y: noseY + 6.4))
            ctx.strokePath()
        }

        // Whiskers
        let wCol: RGBA = (coat == .classicBlack || coat == .tabbyMittens || isNaonao || isExotic || isTagore || isYige || isDobby || isDatou)
            ? RGBA.hex(isTagore ? 0xFFFFFF : 0xFAF8F2, isTagore ? 0.94 : 0.86)
            : RGBA.hex(0x7A7E85, 0.58)
        wCol.setStroke(in: ctx)
        ctx.setLineWidth(isExotic ? 1.15 : 1.0)
        ctx.setLineCap(.round)
        let droopExtra: CGFloat = isExotic ? 3.2 : 0.0
        for sign: CGFloat in [-1, 1] {
            for (dy, endDy): (CGFloat, CGFloat) in [(5.5, 4.0 + droopExtra), (9.0, 9.2 + droopExtra), (12.5, 14.0 + droopExtra)] {
                ctx.move(to: CGPoint(x: sign * (isExotic ? 15.0 : 21.0), y: headY + dy - (isExotic ? 1.5 : 0)))
                ctx.addLine(to: CGPoint(x: sign * (isExotic ? 41.0 : 35.0), y: headY + endDy))
            }
        }
        ctx.strokePath()

        // 6b. Wearable Hat while dangling!
        if physics.assignedHat != .none {
            drawHatGraphic(
                in: ctx,
                hat: physics.assignedHat,
                coat: coat,
                yawRad: 0,
                pitchRad: 0.06,
                centerOffset: CGPoint(x: 0, y: headY),
                bounceY: 0,
                scale: 0.92
            )
        }

        // Orbiting golden stars above head when shaken dizzy!
        if scruffDizzy > 0.12 {
            let dAlpha = min(1.0, (scruffDizzy - 0.12) / 0.25)
            ctx.saveGState()
            ctx.translateBy(x: 0, y: headY - headH - 12.0)
            for i in 0..<3 {
                let ang = physics.dizzyPhase * 0.9 + CGFloat(i) * (.pi * 2.0 / 3.0)
                let sx = cos(ang) * 22.0
                let sy = sin(ang) * 5.5
                let r: CGFloat = 4.0 * (0.75 + 0.25 * sin(ang))
                ctx.saveGState()
                ctx.translateBy(x: sx, y: sy)
                ctx.rotate(by: physics.dizzyPhase + CGFloat(i))
                ctx.setFillColor(red: 1.0, green: 0.86, blue: 0.22, alpha: 0.96 * dAlpha)
                let star = CGMutablePath()
                for k in 0..<8 {
                    let rad = (k % 2 == 0) ? r : r * 0.42
                    let a = CGFloat(k) * .pi * 0.25
                    let pt = CGPoint(x: cos(a) * rad, y: sin(a) * rad)
                    if k == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
                }
                star.closeSubpath()
                ctx.addPath(star)
                ctx.fillPath()
                ctx.restoreGState()
            }
            ctx.restoreGState()
        }

        ctx.restoreGState()
    }

    private static func drawDuoSparks(in ctx: CGContext, sparks: [DuoSpark]) {
        for sp in sparks {
            let p = max(0, min(1, sp.age / max(0.001, sp.lifetime)))
            ctx.saveGState()
            ctx.translateBy(x: sp.position.x, y: sp.position.y)

            if sp.isHeart {
                let fadeIn = min(1.0, p / 0.18)
                let fadeOut = p > 0.62 ? max(0, 1.0 - (p - 0.62) / 0.38) : 1.0
                let alpha = fadeIn * fadeOut * 0.95
                let popScale: CGFloat = p < 0.20 ? (0.55 + 0.52 * (p / 0.20)) : (1.07 - 0.14 * p)
                let sway = sin(p * .pi * 2.2) * 0.14
                ctx.setAlpha(alpha)
                ctx.rotate(by: sway)
                ctx.scaleBy(x: popScale, y: popScale)

                let heart = CGMutablePath()
                heart.move(to: CGPoint(x: 0, y: 6.2))
                heart.addCurve(to: CGPoint(x: -7.5, y: -1.8), control1: CGPoint(x: -4.2, y: 3.4), control2: CGPoint(x: -7.8, y: 1.0))
                heart.addCurve(to: CGPoint(x: 0, y: -3.6), control1: CGPoint(x: -7.5, y: -5.8), control2: CGPoint(x: -2.4, y: -6.4))
                heart.addCurve(to: CGPoint(x: 7.5, y: -1.8), control1: CGPoint(x: 2.4, y: -6.4), control2: CGPoint(x: 7.5, y: -5.8))
                heart.addCurve(to: CGPoint(x: 0, y: 6.2), control1: CGPoint(x: 7.8, y: 1.0), control2: CGPoint(x: 4.2, y: 3.4))
                heart.closeSubpath()

                ctx.setFillColor(red: 1.0, green: 0.43, blue: 0.61, alpha: 1.0)
                ctx.addPath(heart)
                ctx.fillPath()

                ctx.setStrokeColor(red: 1.0, green: 0.86, blue: 0.91, alpha: 0.80)
                ctx.setLineWidth(0.95)
                ctx.addPath(heart)
                ctx.strokePath()

                // Soft glossy catchlight on upper-left lobe
                ctx.setFillColor(red: 1.0, green: 0.96, blue: 0.98, alpha: 0.85)
                ctx.fillEllipse(in: CGRect(x: -4.4, y: -3.6, width: 2.4, height: 1.8))
            } else if sp.isImpact {
                let alpha = max(0, 1.0 - p * p)
                let popScale: CGFloat = p < 0.25 ? (0.55 + 0.65 * (p / 0.25)) : (1.20 - 0.35 * p)
                ctx.setAlpha(alpha)
                ctx.rotate(by: p * 1.1)
                ctx.scaleBy(x: popScale, y: popScale)

                let outerR: CGFloat = 8.4
                let innerR: CGFloat = 3.2
                let burst = CGMutablePath()
                for k in 0..<16 {
                    let r = (k % 2 == 0) ? outerR : innerR
                    let a = CGFloat(k) * (.pi / 8.0)
                    let pt = CGPoint(x: cos(a) * r, y: sin(a) * r)
                    if k == 0 { burst.move(to: pt) } else { burst.addLine(to: pt) }
                }
                burst.closeSubpath()

                ctx.setFillColor(red: 1.0, green: 0.85, blue: 0.24, alpha: 0.98)
                ctx.addPath(burst)
                ctx.fillPath()

                ctx.setStrokeColor(red: 1.0, green: 0.48, blue: 0.16, alpha: 0.92)
                ctx.setLineWidth(1.1)
                ctx.setLineJoin(.round)
                ctx.addPath(burst)
                ctx.strokePath()

                // Crisp white comic core + tiny radiating speed ticks
                ctx.setFillColor(red: 1.0, green: 0.98, blue: 0.88, alpha: 0.95)
                ctx.fillEllipse(in: CGRect(x: -2.0, y: -2.0, width: 4.0, height: 4.0))

                ctx.setStrokeColor(red: 1.0, green: 0.88, blue: 0.34, alpha: 0.85)
                ctx.setLineWidth(1.25)
                ctx.setLineCap(.round)
                for k in 0..<4 {
                    let a = CGFloat(k) * (.pi * 0.5) + 0.42
                    ctx.move(to: CGPoint(x: cos(a) * (outerR + 1.8), y: sin(a) * (outerR + 1.8)))
                    ctx.addLine(to: CGPoint(x: cos(a) * (outerR + 4.8), y: sin(a) * (outerR + 4.8)))
                }
                ctx.strokePath()
            }
            ctx.restoreGState()
        }
    }

    private static func drawEditOverlay(in ctx: CGContext, scale: CGFloat) {
        ctx.saveGState()
        let size = CatPhysics.activeCanvasSize
        let boxRect = CGRect(x: 10, y: 10, width: size.width - 20, height: size.height - 20)
        let boxPath = CGPath(roundedRect: boxRect, cornerWidth: 12, cornerHeight: 12, transform: nil)

        ctx.setFillColor(red: 0.16, green: 0.56, blue: 0.98, alpha: 0.07)
        ctx.addPath(boxPath)
        ctx.fillPath()

        ctx.setStrokeColor(red: 0.20, green: 0.62, blue: 1.0, alpha: 0.92)
        ctx.setLineWidth(1.8)
        ctx.setLineDash(phase: 0, lengths: [6, 4])
        ctx.addPath(boxPath)
        ctx.strokePath()
        ctx.setLineDash(phase: 0, lengths: [])

        for c in editCorners {
            let r: CGFloat = 6.5
            let hRect = CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)
            ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0)
            ctx.fillEllipse(in: hRect)
            ctx.setStrokeColor(red: 0.14, green: 0.52, blue: 0.96, alpha: 1.0)
            ctx.setLineWidth(2.0)
            ctx.strokeEllipse(in: hRect)
        }

        func drawBtn(_ rect: CGRect, title: String, primary: Bool) {
            let p = CGPath(roundedRect: rect, cornerWidth: 11, cornerHeight: 11, transform: nil)
            if primary {
                ctx.setFillColor(red: 0.16, green: 0.54, blue: 0.96, alpha: 0.95)
            } else {
                ctx.setFillColor(red: 0.14, green: 0.15, blue: 0.19, alpha: 0.88)
            }
            ctx.addPath(p)
            ctx.fillPath()
            ctx.setStrokeColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.28)
            ctx.setLineWidth(0.9)
            ctx.addPath(p)
            ctx.strokePath()

            let tl = cachedTextLine(title, styleID: 2)
            drawCenteredTextLine(tl, in: ctx, centerX: rect.midX, centerY: rect.midY)
        }

        drawBtn(editFlipButtonRect, title: L10n.editFlip, primary: false)
        drawBtn(editDoneButtonRect, title: L10n.editDone, primary: true)

        let scaleStr = String(format: "%.0f%%", scale * 100)
        let stl = cachedTextLine(scaleStr, styleID: 3)
        let pill = editScalePillRect(scale: scale)
        let pillPath = CGPath(roundedRect: pill, cornerWidth: pill.height * 0.5, cornerHeight: pill.height * 0.5, transform: nil)
        ctx.setFillColor(red: 0.14, green: 0.15, blue: 0.19, alpha: 0.88)
        ctx.addPath(pillPath)
        ctx.fillPath()
        ctx.setStrokeColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.28)
        ctx.setLineWidth(0.9)
        ctx.addPath(pillPath)
        ctx.strokePath()
        drawCenteredTextLine(stl, in: ctx, centerX: pill.midX, centerY: pill.midY)

        ctx.restoreGState()
    }

    static func headPosition(_ physics: CatPhysics, coat: CatCoatTheme) -> CGPoint {
        let lift = headLift(for: coat)
        let scruff = max(0, min(1, physics.scruffDrag.value))
        return CGPoint(
            x: CatPhysics.seatAnchor.x + physics.bodyShiftX.value + physics.bodyTilt.value * 36 + physics.headYaw.value * 7.5,
            y: 126 + lift + physics.headOffsetY.value + physics.headPitch.value * 4.8 + physics.breathingOffset * 1.1 - scruff * 22.0
        )
    }

    // MARK: - Mini White Mouse

    private static func drawMouse(in ctx: CGContext, physics: CatPhysics, theme: KeyboardTheme) {
        let center = CGPoint(
            x: CatPhysics.mouseBaseCenter.x + physics.mouseOffset.point.x,
            y: CatPhysics.mouseBaseCenter.y + physics.mouseOffset.point.y
        )
        let midPress = max(0, min(1, physics.mousePressMiddle.value))
        let pressShift = max(physics.mousePressLeft.value, max(physics.mousePressRight.value, midPress)) * 1.6

        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y + pressShift)
        ctx.rotate(by: 0.22) // angled naturally for the cat's right paw (facing the cat!)

        // Soft underside shadow
        ctx.setFillColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 0.24)
        ctx.fillEllipse(in: CGRect(x: -13.5, y: -13.5 + 4.0, width: 27, height: 31))

        let bodyRect = CGRect(x: -13.5, y: -16.5, width: 27, height: 33)
        let bodyColor: RGBA
        let borderColor: RGBA
        let wheelColor: RGBA
        switch theme {
        case .classicMilk:
            bodyColor = RGBA(0.955, 0.950, 0.925, 1.0)
            borderColor = RGBA(0.14, 0.14, 0.16, 1.0)
            wheelColor = RGBA(0.96, 0.69, 0.16, 1.0)
        case .midnightHacker:
            bodyColor = RGBA(0.20, 0.21, 0.24, 1.0)
            borderColor = RGBA(0.08, 0.08, 0.10, 1.0)
            wheelColor = RGBA(0.78, 0.95, 0.25, 1.0)
        case .retroCream:
            bodyColor = RGBA(0.89, 0.87, 0.82, 1.0)
            borderColor = RGBA(0.20, 0.19, 0.18, 1.0)
            wheelColor = RGBA(0.88, 0.42, 0.24, 1.0)
        case .christmasHolly:
            bodyColor = RGBA.hex(0xF7F3E8)
            borderColor = RGBA.hex(0x183626)
            wheelColor = RGBA.hex(0xB8292F)
        }

        // Mouse body (palm-rest dome toward cat at top, click buttons & scroll wheel away from cat at bottom!)
        bodyColor.setFill(in: ctx)
        ctx.fillEllipse(in: bodyRect)

        // Subtle click flash highlight (cat-facing: left button = inner right side, right button = outer left side!)
        let clickFlashRGBA = (theme == .christmasHolly) ? RGBA.hex(0xE8C66A, 0.45) : RGBA(0.79, 0.95, 0.25, 0.38)
        if physics.mousePressLeft.value > 0.05 {
            ctx.saveGState()
            ctx.addEllipse(in: bodyRect)
            ctx.clip()
            clickFlashRGBA.withAlpha(clickFlashRGBA.a * physics.mousePressLeft.value).setFill(in: ctx)
            ctx.fill(CGRect(x: 0, y: 0, width: 14, height: 17))
            ctx.restoreGState()
        }
        if physics.mousePressRight.value > 0.05 {
            ctx.saveGState()
            ctx.addEllipse(in: bodyRect)
            ctx.clip()
            clickFlashRGBA.withAlpha(clickFlashRGBA.a * physics.mousePressRight.value).setFill(in: ctx)
            ctx.fill(CGRect(x: -14, y: 0, width: 14, height: 17))
            ctx.restoreGState()
        }

        // Button split seam pointing forward (bottom, away from cat!)
        borderColor.withAlpha(0.32).setStroke(in: ctx)
        ctx.setLineWidth(1.05)
        ctx.move(to: CGPoint(x: 0, y: 16))
        ctx.addLine(to: CGPoint(x: 0, y: 1.5))
        ctx.strokePath()

        // Signature amber scroll wheel on the front (bottom) half facing away from cat
        let wheelRect = CGRect(x: -1.9, y: 2.5 + midPress * 1.3, width: 3.8, height: max(5.6, 8.5 - midPress * 1.4))
        let wheelPath = CGPath(roundedRect: wheelRect, cornerWidth: 1.9, cornerHeight: 1.9, transform: nil)
        let activeWheelColor = midPress > 0.05 ? wheelColor.blended(with: .white, t: midPress * 0.45) : wheelColor
        activeWheelColor.setFill(in: ctx)
        ctx.addPath(wheelPath)
        ctx.fillPath()
        if midPress > 0.05 {
            let wheelRing = (theme == .christmasHolly) ? RGBA.hex(0xE8C66A, 0.88 * midPress) : RGBA(0.79, 0.95, 0.25, 0.85 * midPress)
            wheelRing.setStroke(in: ctx)
            ctx.setLineWidth(1.2)
            ctx.addPath(wheelPath)
            ctx.strokePath()
        }

        // Outer crisp outline
        borderColor.setStroke(in: ctx)
        ctx.setLineWidth(1.7)
        ctx.strokeEllipse(in: bodyRect)

        ctx.restoreGState()
    }

    // MARK: - Sleek 2.5D Glass Magic Trackpad

    private struct TrackpadCacheKey: Equatable {
        let theme: KeyboardTheme
        let scale: CGSize
    }

    private struct TrackpadArtwork {
        let key: TrackpadCacheKey
        let bitmap: KeyboardBitmap
        let glassPath: CGPath
    }

    // Cached BGRA8888 Magic Trackpad base keyed by (theme, scale) — zero per-frame vector cost when idle!
    private static var trackpadArtwork: TrackpadArtwork?
    private static let trackpadCenter = CGPoint(x: 76.0, y: 255.0)

    private static func trackpadDeckPoint(u: CGFloat, v: CGFloat) -> CGPoint {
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

    private static func currentRasterScale(in ctx: CGContext) -> CGSize {
        let transform = ctx.userSpaceToDeviceSpaceTransform
        func snap(_ value: CGFloat) -> CGFloat { min(4, max(1, (value * 4).rounded(.up) / 4)) }
        return CGSize(width: snap(hypot(transform.a, transform.b)),
                      height: snap(hypot(transform.c, transform.d)))
    }

    private static func makeTrackpadArtwork(key: TrackpadCacheKey) -> TrackpadArtwork? {
        // Sleek rectangular 1.42:1 Apple Magic Trackpad housing & edge-to-edge glass deck beside the 65% board
        let rTL = trackpadDeckPoint(u: -0.15, v: -0.03)
        let rTR = trackpadDeckPoint(u: 1.01, v: -0.03)
        let rBR = trackpadDeckPoint(u: 1.01, v: 1.03)
        let rBL = trackpadDeckPoint(u: -0.15, v: 1.03)

        let backDepth: CGFloat = 2.4
        let frontDepth: CGFloat = 3.6
        let wTL = CGPoint(x: rTL.x, y: rTL.y + backDepth)
        let wTR = CGPoint(x: rTR.x, y: rTR.y + backDepth)
        let wBR = CGPoint(x: rBR.x, y: rBR.y + frontDepth)
        let wBL = CGPoint(x: rBL.x, y: rBL.y + frontDepth)

        let outerShadow = roundedQuadPath(
            tl: CGPoint(x: wTL.x - 0.6, y: wTL.y + 2.2),
            tr: CGPoint(x: wTR.x + 0.6, y: wTR.y + 2.2),
            br: CGPoint(x: wBR.x + 0.8, y: wBR.y + 3.0),
            bl: CGPoint(x: wBL.x - 0.8, y: wBL.y + 3.0),
            radius: 5.8
        )
        let coreShadow = roundedQuadPath(
            tl: CGPoint(x: wTL.x, y: wTL.y + 1.2),
            tr: CGPoint(x: wTR.x, y: wTR.y + 1.2),
            br: CGPoint(x: wBR.x, y: wBR.y + 1.8),
            bl: CGPoint(x: wBL.x, y: wBL.y + 1.8),
            radius: 5.2
        )
        let wedgePath = roundedQuadPath(tl: wTL, tr: wTR, br: wBR, bl: wBL, radius: 4.8)
        let rimPath = roundedQuadPath(tl: rTL, tr: rTR, br: rBR, bl: rBL, radius: 4.5)

        let gTL = trackpadDeckPoint(u: -0.095, v: 0.025)
        let gTR = trackpadDeckPoint(u: 0.960, v: 0.025)
        let gBR = trackpadDeckPoint(u: 0.960, v: 0.965)
        let gBL = trackpadDeckPoint(u: -0.095, v: 0.965)
        let glassPath = roundedQuadPath(tl: gTL, tr: gTR, br: gBR, bl: gBL, radius: 3.6)

        let wedgeTop: RGBA
        let wedgeBot: RGBA
        let wedgeBorder: RGBA
        let rimFill: RGBA
        let rimCatchlight: RGBA
        let glassTop: RGBA
        let glassBot: RGBA
        let glassSeam: RGBA
        let lusterAlpha: CGFloat

        switch key.theme {
        case .classicMilk:
            wedgeTop = RGBA(0.77, 0.79, 0.83, 1.0)
            wedgeBot = RGBA(0.58, 0.60, 0.65, 1.0)
            wedgeBorder = RGBA(0.16, 0.17, 0.20, 0.68)
            rimFill = RGBA(0.86, 0.88, 0.91, 1.0)
            rimCatchlight = RGBA(1.0, 1.0, 1.0, 0.84)
            glassTop = RGBA(0.978, 0.980, 0.986, 1.0)
            glassBot = RGBA(0.932, 0.939, 0.950, 1.0)
            glassSeam = RGBA(0.65, 0.68, 0.73, 0.56)
            lusterAlpha = 0.42
        case .midnightHacker:
            wedgeTop = RGBA(0.15, 0.16, 0.19, 1.0)
            wedgeBot = RGBA(0.07, 0.08, 0.10, 1.0)
            wedgeBorder = RGBA(0.04, 0.04, 0.06, 0.92)
            rimFill = RGBA(0.28, 0.30, 0.35, 1.0)
            rimCatchlight = RGBA(0.68, 0.72, 0.80, 0.42)
            glassTop = RGBA(0.182, 0.192, 0.222, 1.0)
            glassBot = RGBA(0.132, 0.140, 0.166, 1.0)
            glassSeam = RGBA(0.07, 0.08, 0.10, 0.86)
            lusterAlpha = 0.07
        case .retroCream:
            wedgeTop = RGBA(0.73, 0.70, 0.64, 1.0)
            wedgeBot = RGBA(0.53, 0.50, 0.45, 1.0)
            wedgeBorder = RGBA(0.20, 0.19, 0.17, 0.72)
            rimFill = RGBA(0.83, 0.80, 0.74, 1.0)
            rimCatchlight = RGBA(1.0, 0.98, 0.93, 0.74)
            glassTop = RGBA(0.942, 0.926, 0.882, 1.0)
            glassBot = RGBA(0.886, 0.866, 0.814, 1.0)
            glassSeam = RGBA(0.60, 0.57, 0.51, 0.58)
            lusterAlpha = 0.32
        case .christmasHolly:
            wedgeTop = RGBA.hex(0x183626)
            wedgeBot = RGBA.hex(0x0F2419)
            wedgeBorder = RGBA.hex(0x07130C, 0.92)
            rimFill = RGBA.hex(0x234B35)
            rimCatchlight = RGBA.hex(0xE8C66A, 0.86)
            glassTop = RGBA.hex(0x254F38)
            glassBot = RGBA.hex(0x163424)
            glassSeam = RGBA.hex(0xE8C66A, 0.46)
            lusterAlpha = 0.16
        }

        let bounds = outerShadow.boundingBoxOfPath.union(rimPath.boundingBoxOfPath).insetBy(dx: -3, dy: -3)
        guard let bitmap = KeyboardBitmap(bounds: bounds, scale: key.scale, draw: { tctx in
            // 1. Soft dual-layer drop shadow
            tctx.setFillColor(red: 0, green: 0, blue: 0, alpha: 0.12)
            tctx.addPath(outerShadow)
            tctx.fillPath()
            tctx.setFillColor(red: 0, green: 0, blue: 0, alpha: 0.18)
            tctx.addPath(coreShadow)
            tctx.fillPath()

            // 2. Anodized aluminum lower wedge housing
            tctx.saveGState()
            tctx.addPath(wedgePath)
            tctx.clip()
            if let wGrad = CGGradient(
                colorsSpace: sharedRGBSpace,
                colors: [wedgeTop.cgColor, wedgeBot.cgColor] as CFArray,
                locations: [0.0, 1.0]
            ) {
                tctx.drawLinearGradient(
                    wGrad,
                    start: CGPoint(x: rTL.x, y: rTL.y),
                    end: CGPoint(x: wBR.x, y: wBR.y),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
            }
            tctx.restoreGState()

            wedgeBorder.setStroke(in: tctx)
            tctx.setLineWidth(1.05)
            tctx.addPath(wedgePath)
            tctx.strokePath()

            // 3. Brushed aluminum chamfered upper rim + specular top catchlight
            rimFill.setFill(in: tctx)
            tctx.addPath(rimPath)
            tctx.fillPath()

            wedgeBorder.withAlpha((key.theme == .midnightHacker || key.theme == .christmasHolly) ? 0.82 : 0.45).setStroke(in: tctx)
            tctx.setLineWidth(0.85)
            tctx.addPath(rimPath)
            tctx.strokePath()

            rimCatchlight.setStroke(in: tctx)
            tctx.setLineWidth(0.75)
            tctx.setLineCap(.round)
            tctx.move(to: CGPoint(x: rTL.x + 3.2, y: rTL.y + 0.45))
            tctx.addLine(to: CGPoint(x: rTR.x - 3.2, y: rTR.y + 0.45))
            tctx.strokePath()

            // 4. Frosted silver-white / matte space-black multi-touch glass deck
            tctx.saveGState()
            tctx.addPath(glassPath)
            tctx.clip()
            if let gGrad = CGGradient(
                colorsSpace: sharedRGBSpace,
                colors: [glassTop.cgColor, glassBot.cgColor] as CFArray,
                locations: [0.0, 1.0]
            ) {
                tctx.drawLinearGradient(
                    gGrad,
                    start: gTL,
                    end: gBR,
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
            }
            // Subtle diagonal frosted glass sheen band
            if let sheenGrad = CGGradient(
                colorsSpace: sharedRGBSpace,
                colors: [
                    RGBA(1, 1, 1, lusterAlpha).cgColor,
                    RGBA(1, 1, 1, 0.0).cgColor
                ] as CFArray,
                locations: [0.0, 1.0]
            ) {
                tctx.drawLinearGradient(
                    sheenGrad,
                    start: gTL,
                    end: CGPoint(x: (gTL.x + gBR.x) * 0.54, y: (gTL.y + gBR.y) * 0.56),
                    options: []
                )
            }
            tctx.restoreGState()

            glassSeam.setStroke(in: tctx)
            tctx.setLineWidth(0.70)
            tctx.addPath(glassPath)
            tctx.strokePath()
        }) else {
            return nil
        }

        return TrackpadArtwork(key: key, bitmap: bitmap, glassPath: glassPath)
    }

    private static func drawTrackpad(
        in ctx: CGContext,
        physics: CatPhysics,
        theme: KeyboardTheme,
        eyeTheme: EyeColorTheme
    ) {
        let scale = currentRasterScale(in: ctx)
        let key = TrackpadCacheKey(theme: theme, scale: scale)
        if trackpadArtwork?.key != key {
            trackpadArtwork = makeTrackpadArtwork(key: key)
        }
        guard let artwork = trackpadArtwork else { return }

        let leftPress = max(0, min(1, physics.mousePressLeft.value))
        let rightPress = max(0, min(1, physics.mousePressRight.value))
        let midPress = max(0, min(1, physics.mousePressMiddle.value))
        let pressMax = max(leftPress, max(rightPress, midPress))
        let offset = physics.mouseOffset.point
        let moveMag = hypot(offset.x, offset.y)
        let moveEnergy = min(1.0, moveMag / 7.5)

        ctx.saveGState()
        if pressMax > 0.005 {
            // Subtle tactile Force-Touch deck dip on click
            ctx.translateBy(x: 0, y: pressMax * 0.95)
        }
        artwork.bitmap.draw(in: ctx)

        // Responsive touch/click glow ripple on the glass under the paw when clicking or gliding!
        let touchEnergy = max(moveEnergy * 0.82, pressMax)
        if physics.leftPawOnMouse && touchEnergy > 0.02 {
            let rawTouch = CGPoint(
                x: trackpadCenter.x + offset.x,
                y: trackpadCenter.y + offset.y
            )
            let touchPt = CGPoint(
                x: max(53.5, min(93.5, rawTouch.x)),
                y: max(240.5, min(269.5, rawTouch.y))
            )

            let baseEye = eyePrimaryRGBA(eyeTheme)
            let baseGlow: RGBA
            switch theme {
            case .midnightHacker:
                baseGlow = baseEye.blended(with: RGBA(0.76, 0.96, 0.28, 1.0), t: 0.35)
            case .classicMilk:
                baseGlow = baseEye.blended(with: RGBA(0.20, 0.62, 0.96, 1.0), t: 0.58)
            case .retroCream:
                baseGlow = baseEye.blended(with: RGBA(0.90, 0.48, 0.22, 1.0), t: 0.52)
            case .christmasHolly:
                baseGlow = baseEye.blended(with: RGBA.hex(0xF5D06A), t: 0.78)
            }
            let clickTint = rightPress > leftPress
                ? baseGlow.blended(with: (theme == .christmasHolly ? RGBA.hex(0xE8534A) : RGBA(0.96, 0.52, 0.24, 1.0)), t: 0.45)
                : baseGlow

            let touchAlphaBase: CGFloat = (theme == .midnightHacker || theme == .christmasHolly) ? 0.36 : 0.24

            ctx.saveGState()
            ctx.addPath(artwork.glassPath)
            ctx.clip()

            drawRadialGlow(
                in: ctx,
                center: touchPt,
                radius: 9.0 + moveEnergy * 2.5 + pressMax * 5.2,
                color: clickTint.withAlpha(touchAlphaBase * touchEnergy)
            )

            if pressMax > 0.02 {
                let rippleRadius = 4.8 + pressMax * 7.4
                let ringAlpha = ((theme == .midnightHacker || theme == .christmasHolly) ? 0.72 : 0.50) * pressMax
                clickTint.withAlpha(ringAlpha).setStroke(in: ctx)
                ctx.setLineWidth(1.2)
                ctx.strokeEllipse(in: CGRect(
                    x: touchPt.x - rippleRadius,
                    y: touchPt.y - rippleRadius * 0.78,
                    width: rippleRadius * 2.0,
                    height: rippleRadius * 1.56
                ))
            }

            ctx.restoreGState()
        }

        ctx.restoreGState()
    }

    // MARK: - Mini Angled 65% Mechanical Keyboard (facing the cat!)

    private struct KeyboardBitmap {
        let image: CGImage
        let bounds: CGRect

        init?(bounds: CGRect, scale: CGSize, draw: (CGContext) -> Void) {
            let pixels = CGRect(x: bounds.minX * scale.width, y: bounds.minY * scale.height,
                                width: bounds.width * scale.width, height: bounds.height * scale.height).integral
            let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
            guard let ctx = CGContext(data: nil, width: Int(pixels.width), height: Int(pixels.height),
                                      bitsPerComponent: 8, bytesPerRow: Int(pixels.width) * 4, space: CatRenderer.sharedRGBSpace,
                                      bitmapInfo: bitmapInfo) else { return nil }
            ctx.translateBy(x: -pixels.minX, y: pixels.maxY)
            ctx.scaleBy(x: scale.width, y: -scale.height)
            ctx.setAllowsAntialiasing(true)
            ctx.setShouldAntialias(true)
            draw(ctx)
            guard let image = ctx.makeImage() else { return nil }
            self.image = image
            self.bounds = CGRect(x: pixels.minX / scale.width, y: pixels.minY / scale.height,
                                 width: pixels.width / scale.width, height: pixels.height / scale.height)
        }

        func draw(in ctx: CGContext) {
            ctx.saveGState()
            ctx.translateBy(x: bounds.minX, y: bounds.maxY)
            ctx.scaleBy(x: 1, y: -1)
            ctx.draw(image, in: CGRect(origin: .zero, size: bounds.size))
            ctx.restoreGState()
        }
    }

    private struct KeyboardStyle: Equatable {
        let theme: KeyboardTheme
        let showLegends: Bool
        let flipped: Bool
        let scale: CGSize
    }

    private struct KeyLegendLayout {
        let line: CTLine
        let width: CGFloat
        let ascent: CGFloat
        let descent: CGFloat
        let transform: CGAffineTransform

        func draw(in ctx: CGContext) {
            ctx.saveGState()
            ctx.concatenate(transform)
            ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
            ctx.textPosition = CGPoint(x: -width * 0.5, y: (ascent - descent) * 0.5)
            CTLineDraw(line, ctx)
            ctx.restoreGState()
        }
    }

    private struct KeyboardKeyArtwork {
        let key: PhysicalKey
        let center: CGPoint
        let path: CGPath
        let fill: RGBA
        let border: CGColor
        let legend: KeyLegendLayout?
        let su0: CGFloat
        let su1: CGFloat
        let sv0: CGFloat
        let sv1: CGFloat
    }

    private struct KeyboardArtwork {
        let style: KeyboardStyle
        let chassis: KeyboardBitmap?
        let idle: KeyboardBitmap?
        let keys: [KeyboardKeyArtwork]
        let keyIndexByKey: [PhysicalKey: Int]
        let deckCGColor: CGColor
        let deckPath: CGPath
        let deckStart: CGPoint
        let deckEnd: CGPoint
    }

    // Keep only the currently displayed keyboard (just 2 bitmaps: chassis + idle!).
    private static var keyboardArtwork: KeyboardArtwork?
    private static let marqueeStops: [CGFloat] = (0..<24).map { CGFloat($0) / 23.0 }

    private static func drawKeyboard(
        in ctx: CGContext,
        physics: CatPhysics,
        theme: KeyboardTheme,
        eyeTheme: EyeColorTheme,
        showLegends: Bool,
        flipped: Bool,
        marquee: Bool
    ) {
        let transform = ctx.userSpaceToDeviceSpaceTransform
        // Round up in quarter steps so dragging a resize handle does not rebuild the cache every tick.
        func rasterScale(_ value: CGFloat) -> CGFloat { min(4, max(1, (value * 4).rounded(.up) / 4)) }
        let scale = CGSize(width: rasterScale(hypot(transform.a, transform.b)),
                           height: rasterScale(hypot(transform.c, transform.d)))
        let style = KeyboardStyle(theme: theme, showLegends: showLegends, flipped: flipped, scale: scale)
        if keyboardArtwork?.style != style {
            keyboardArtwork = makeKeyboardArtwork(style: style)
        }
        guard let artwork = keyboardArtwork else { return }

        let baseGlowRGBA = eyeGlowRGBA(eyeTheme)
        let glowRGBA = (theme == .christmasHolly)
            ? baseGlowRGBA.blended(with: RGBA.hex(0xF5D26E, 0.90), t: 0.50)
            : baseGlowRGBA
        if !marquee {
            if let idle = artwork.idle {
                idle.draw(in: ctx)
                if !physics.keyGlow.isEmpty {
                    var activeIndices: [Int] = []
                    activeIndices.reserveCapacity(physics.keyGlow.count)
                    for (k, g) in physics.keyGlow where g > 0.001 {
                        if let idx = artwork.keyIndexByKey[k] {
                            activeIndices.append(idx)
                        }
                    }
                    if activeIndices.count > 1 { activeIndices.sort() }
                    ctx.saveGState()
                    ctx.setFillColor(artwork.deckCGColor)
                    ctx.setStrokeColor(artwork.deckCGColor)
                    ctx.setLineWidth(0.8)
                    for idx in activeIndices {
                        ctx.addPath(artwork.keys[idx].path)
                        ctx.drawPath(using: .fillStroke)
                    }
                    ctx.restoreGState()
                    for idx in activeIndices {
                        let key = artwork.keys[idx]
                        drawKeyboardKey(key, in: ctx, glow: physics.keyGlow[key.key] ?? 0,
                                        glowRGBA: glowRGBA, backlight: nil)
                    }
                }
            } else {
                artwork.chassis?.draw(in: ctx)
                for key in artwork.keys {
                    drawKeyboardKey(key, in: ctx, glow: physics.keyGlow[key.key] ?? 0,
                                    glowRGBA: glowRGBA, backlight: nil)
                }
            }
        } else {
            artwork.chassis?.draw(in: ctx)
            let rawPhase = physics.marqueePhase
            let phase = rawPhase.truncatingRemainder(dividingBy: 1)
            let requestedMode = CatSettings.shared.marqueeMode
            let effectiveMode: KeyboardMarqueeMode
            if requestedMode == .all {
                let cycleIdx = Int(floor(rawPhase / 1.5)) % 3
                effectiveMode = cycleIdx == 0 ? .sweep : (cycleIdx == 1 ? .loop : .ripple)
            } else {
                effectiveMode = requestedMode
            }
            let backlight = KeyboardMarquee(
                phase: phase,
                mode: effectiveMode,
                color: hsvRGBA(hue: phase + 0.52, saturation: 0.55, value: 1),
                start: artwork.deckStart,
                end: artwork.deckEnd
            )
            drawMarquee(backlight, in: ctx, clippedTo: artwork.deckPath)
            for key in artwork.keys {
                drawKeyboardKey(key, in: ctx, glow: physics.keyGlow[key.key] ?? 0,
                                glowRGBA: glowRGBA, backlight: backlight)
            }
        }

        // Signature soft chartreuse backlit glow halos on active keys!
        for (key, glow) in physics.keyGlow where glow > 0.05 {
            let center = KeyboardLayout.canvasPoint(for: key)
            drawRadialGlow(in: ctx, center: center, radius: 17.0 + glow * 6.0,
                           color: glowRGBA.withAlpha(0.36 * glow))
        }
    }

    private static func makeKeyboardArtwork(style: KeyboardStyle) -> KeyboardArtwork {
        let tl = KeyboardLayout.screenQuadPoint(su: -0.012, sv: -0.04)
        let tr = KeyboardLayout.screenQuadPoint(su: 1.012, sv: -0.04)
        let bl = KeyboardLayout.screenQuadPoint(su: -0.016, sv: 1.04)
        let br = KeyboardLayout.screenQuadPoint(su: 1.016, sv: 1.04)

        let caseDepth: CGFloat = 6.0 // deeper case reads as a chunky 3D mechanical board

        let shadowPath = roundedQuadPath(
            tl: CGPoint(x: tl.x, y: tl.y + caseDepth + 2),
            tr: CGPoint(x: tr.x, y: tr.y + caseDepth + 2),
            br: CGPoint(x: br.x, y: br.y + caseDepth + 3),
            bl: CGPoint(x: bl.x, y: bl.y + caseDepth + 3),
            radius: 6
        )

        let baseColor: RGBA
        let deckColor: RGBA
        let keyColor: RGBA
        let keyBorderColor: RGBA
        let accentColor: RGBA

        switch style.theme {
        case .classicMilk:
            baseColor = RGBA(0.10, 0.10, 0.12, 1.0)
            deckColor = RGBA(0.14, 0.14, 0.16, 1.0)
            keyColor = RGBA(0.968, 0.964, 0.942, 1.0)
            keyBorderColor = RGBA(0.60, 0.59, 0.56, 0.82)
            accentColor = RGBA(0.97, 0.70, 0.16, 1.0)
        case .midnightHacker:
            baseColor = RGBA(0.06, 0.06, 0.08, 1.0)
            deckColor = RGBA(0.10, 0.11, 0.13, 1.0)
            keyColor = RGBA(0.21, 0.22, 0.25, 1.0)
            keyBorderColor = RGBA(0.10, 0.10, 0.12, 0.95)
            accentColor = RGBA(0.77, 0.94, 0.25, 1.0)
        case .retroCream:
            baseColor = RGBA(0.25, 0.24, 0.22, 1.0)
            deckColor = RGBA(0.38, 0.36, 0.33, 1.0)
            keyColor = RGBA(0.90, 0.88, 0.82, 1.0)
            keyBorderColor = RGBA(0.52, 0.49, 0.45, 0.86)
            accentColor = RGBA(0.88, 0.42, 0.24, 1.0)
        case .christmasHolly:
            baseColor = RGBA.hex(0x0F2419)
            deckColor = RGBA.hex(0x183626)
            keyColor = RGBA.hex(0xF7F3E8)
            keyBorderColor = RGBA.hex(0x0C1C13, 0.88)
            accentColor = RGBA.hex(0xB8292F)
        }
        let hollyModifierColor = RGBA.hex(0x234B35)

        let lowerChassis = roundedQuadPath(
            tl: CGPoint(x: tl.x, y: tl.y + caseDepth),
            tr: CGPoint(x: tr.x, y: tr.y + caseDepth),
            br: CGPoint(x: br.x, y: br.y + caseDepth),
            bl: CGPoint(x: bl.x, y: bl.y + caseDepth),
            radius: 5.5
        )
        let topChassis = roundedQuadPath(tl: tl, tr: tr, br: br, bl: bl, radius: 5.0)
        let bounds = shadowPath.boundingBoxOfPath.union(lowerChassis.boundingBoxOfPath)
            .union(topChassis.boundingBoxOfPath).insetBy(dx: -2, dy: -2)
        let deckCG = deckColor.cgColor
        let chassis = KeyboardBitmap(bounds: bounds, scale: style.scale) { ctx in
            ctx.setFillColor(red: 0, green: 0, blue: 0, alpha: 0.22)
            ctx.addPath(shadowPath)
            ctx.fillPath()
            baseColor.setFill(in: ctx)
            ctx.addPath(lowerChassis)
            ctx.fillPath()
            if style.theme == .christmasHolly {
                // Deep pine-forest anodized aluminum chassis gradient + festive warm-gold specular rim highlight!
                ctx.saveGState()
                ctx.addPath(topChassis)
                ctx.clip()
                if let deckGrad = CGGradient(
                    colorsSpace: sharedRGBSpace,
                    colors: [RGBA.hex(0x1F4430).cgColor, deckColor.cgColor, baseColor.cgColor] as CFArray,
                    locations: [0.0, 0.55, 1.0]
                ) {
                    ctx.drawLinearGradient(
                        deckGrad,
                        start: tl,
                        end: br,
                        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                    )
                } else {
                    deckColor.setFill(in: ctx)
                    ctx.fill(bounds)
                }
                ctx.restoreGState()

                // Champagne-gold anodized rim bevel around top deck
                RGBA.hex(0xE8C66A, 0.68).setStroke(in: ctx)
                ctx.setLineWidth(1.15)
                ctx.addPath(topChassis)
                ctx.strokePath()

                // Crisp top-edge warm-gold specular catchlight
                RGBA.hex(0xF8E196, 0.86).setStroke(in: ctx)
                ctx.setLineWidth(0.90)
                ctx.setLineCap(.round)
                ctx.move(to: CGPoint(x: tl.x + 5.0, y: tl.y + 0.55))
                ctx.addLine(to: CGPoint(x: tr.x - 5.0, y: tr.y + 0.55))
                ctx.strokePath()
            } else {
                deckColor.setFill(in: ctx)
                ctx.addPath(topChassis)
                ctx.fillPath()
            }
        }

        // Individual 3D mechanical keycaps — vector paths + cached CoreText CTLine legends (zero per-key bitmaps!)
        let padU: CGFloat = 0.0028
        let padV: CGFloat = 0.014
        let border = keyBorderColor.cgColor

        var indexMap: [PhysicalKey: Int] = [:]
        indexMap.reserveCapacity(KeyboardLayout.keycaps.count)

        let keys: [KeyboardKeyArtwork] = KeyboardLayout.keycaps.enumerated().map { idx, cap in
            indexMap[cap.key] = idx
            let su0 = (1.0 - (cap.xUnits + cap.widthUnits)) + padU
            let su1 = (1.0 - cap.xUnits) - padU
            let sv0 = (1.0 - CGFloat(cap.row + 1) / 5.0) + padV
            let sv1 = (1.0 - CGFloat(cap.row) / 5.0) - padV

            let kTL = KeyboardLayout.screenQuadPoint(su: su0, sv: sv0)
            let kTR = KeyboardLayout.screenQuadPoint(su: su1, sv: sv0)
            let kBR = KeyboardLayout.screenQuadPoint(su: su1, sv: sv1)
            let kBL = KeyboardLayout.screenQuadPoint(su: su0, sv: sv1)

            let kPath = roundedQuadPath(tl: kTL, tr: kTR, br: kBR, bl: kBL, radius: 1.6)
            let center = CGPoint(x: (kTL.x + kTR.x + kBR.x + kBL.x) * 0.25,
                                 y: (kTL.y + kTR.y + kBR.y + kBL.y) * 0.25)
            let isHollyModifier: Bool
            switch cap.key {
            case .backspace, .tab, .capsLock, .leftShift, .rightShift,
                 .leftControl, .leftOption, .leftCommand, .rightCommand, .rightOption,
                 .fn, .rightControl, .forwardDelete,
                 .arrowUp, .arrowLeft, .arrowDown, .arrowRight:
                isHollyModifier = true
            default:
                isHollyModifier = false
            }

            let fill: RGBA
            if cap.isAmberAccent {
                fill = accentColor
            } else if style.theme == .christmasHolly && isHollyModifier {
                fill = hollyModifierColor
            } else {
                fill = keyColor
            }

            var legendLayout: KeyLegendLayout?
            if style.showLegends {
                let isSpace = cap.key == .space
                let legend = isSpace ? "space" : keycapLegend(cap.key)
                if !legend.isEmpty {
                    var labelCenter = keycapTopCenter(su0: su0, su1: su1, sv0: sv0, sv1: sv1, press: 0)
                    if isSpace {
                        let ki = keycapInset(0)
                        labelCenter = KeyboardLayout.screenQuadPoint(
                            su: su0 + (su1 - su0) * 0.82,
                            sv: ((sv0 + ki.top) + (sv1 - ki.bottom)) * 0.5
                        )
                    }
                    let textCG: CGColor
                    if style.theme == .christmasHolly {
                        textCG = (cap.isAmberAccent || isHollyModifier) ? cgColorKeyLegendHollyGold : cgColorKeyLegendHollyDark
                    } else {
                        textCG = (cap.isAmberAccent || style.theme != .midnightHacker) ? cgColorKeyLegendDark : cgColorKeyLegendLight
                    }
                    let font = legend.count <= 1 ? fontKeyLegendSingle : fontKeyLegendMulti
                    let tlLine = makeTextLine(text: legend, font: font, color: textCG)
                    var transform = CGAffineTransform(translationX: labelCenter.x, y: labelCenter.y).rotated(by: .pi + 0.052)
                    if style.flipped { transform = transform.scaledBy(x: -1, y: 1) }
                    legendLayout = KeyLegendLayout(
                        line: tlLine.line,
                        width: tlLine.width,
                        ascent: tlLine.ascent,
                        descent: tlLine.descent,
                        transform: transform
                    )
                }
            }
            return KeyboardKeyArtwork(
                key: cap.key,
                center: center,
                path: kPath,
                fill: fill,
                border: border,
                legend: legendLayout,
                su0: su0,
                su1: su1,
                sv0: sv0,
                sv1: sv1
            )
        }

        let idle = KeyboardBitmap(bounds: bounds, scale: style.scale) { ctx in
            chassis?.draw(in: ctx)
            for key in keys {
                drawKeycap(
                    in: ctx,
                    path: key.path,
                    su0: key.su0,
                    su1: key.su1,
                    sv0: key.sv0,
                    sv1: key.sv1,
                    fill: key.fill,
                    press: 0,
                    border: key.border
                )
                key.legend?.draw(in: ctx)
            }
        }
        return KeyboardArtwork(
            style: style,
            chassis: chassis,
            idle: idle,
            keys: keys,
            keyIndexByKey: indexMap,
            deckCGColor: deckCG,
            deckPath: topChassis,
            deckStart: tl,
            deckEnd: br
        )
    }

    private static func drawKeyboardKey(_ key: KeyboardKeyArtwork, in ctx: CGContext, glow: CGFloat,
                                        glowRGBA: RGBA, backlight: KeyboardMarquee? = nil) {
        if backlight == nil && glow <= 0.01 {
            drawKeycap(
                in: ctx,
                path: key.path,
                su0: key.su0,
                su1: key.su1,
                sv0: key.sv0,
                sv1: key.sv1,
                fill: key.fill,
                press: 0,
                border: key.border
            )
            key.legend?.draw(in: ctx)
            return
        }

        let illumination = backlight?.illumination(at: key.center) ?? 0
        var color = key.fill
        if let backlight, illumination > 0.015 {
            let lit = backlight.color.blended(with: .white, t: illumination * illumination * 0.5)
            color = color.blended(with: lit, t: illumination * 0.88)
        }
        if glow > 0.01 {
            color = color.blended(with: glowRGBA, t: glow * 0.55)
        }

        // 3D mechanical keycap: outer skirt stays anchored on the switch plate while the inset top face sinks (~1.4 * glow pt)!
        let activePress = glow > 0.01 ? glow : 0
        if let backlight, illumination > 0.10 {
            let stroke = backlight.color.withAlpha(illumination * 215.0 / 255.0).cgColor
            drawKeycap(
                in: ctx,
                path: key.path,
                su0: key.su0,
                su1: key.su1,
                sv0: key.sv0,
                sv1: key.sv1,
                fill: color,
                press: activePress,
                border: stroke,
                borderWidth: 1.0
            )
        } else {
            drawKeycap(
                in: ctx,
                path: key.path,
                su0: key.su0,
                su1: key.su1,
                sv0: key.sv0,
                sv1: key.sv1,
                fill: color,
                press: activePress,
                border: key.border
            )
        }

        if let backlight, illumination > 0.45 {
            ctx.saveGState()
            ctx.translateBy(x: key.center.x, y: key.center.y)
            ctx.scaleBy(x: 15.0, y: 10.5)
            let bloom = (illumination - 0.45) / 0.55
            drawRadialGlow(in: ctx, center: .zero, radius: 1.0,
                           color: backlight.color.withAlpha(bloom * 135.0 / 255.0))
            ctx.restoreGState()
        }

        if let legend = key.legend {
            if activePress > 0 {
                let rest = keycapTopCenter(su0: key.su0, su1: key.su1, sv0: key.sv0, sv1: key.sv1, press: 0)
                let now = keycapTopCenter(su0: key.su0, su1: key.su1, sv0: key.sv0, sv1: key.sv1, press: activePress)
                ctx.saveGState()
                ctx.translateBy(x: now.x - rest.x, y: now.y - rest.y)
                legend.draw(in: ctx)
                ctx.restoreGState()
            } else {
                legend.draw(in: ctx)
            }
        }
    }

    // MARK: - 3D Mechanical Keycap Geometry & Shading

    /// Insets of the sculpted keycap top face inside its plate footprint, in keyboard quad units (su / sv).
    private struct KeycapInset {
        let side: CGFloat
        let top: CGFloat
        let bottom: CGFloat
    }

    private static func keycapInset(_ press: CGFloat) -> KeycapInset {
        // Resting: ~0.5pt back bevel, ~2.0pt front skirt wall. Fully pressed (press=1), top face sinks ~1.4pt down.
        let travel = max(0, min(1, press)) * 0.032
        return KeycapInset(side: 0.0042, top: 0.012 + travel, bottom: 0.046 - travel)
    }

    private static func keycapTopQuad(
        su0: CGFloat,
        su1: CGFloat,
        sv0: CGFloat,
        sv1: CGFloat,
        press: CGFloat
    ) -> (tl: CGPoint, tr: CGPoint, br: CGPoint, bl: CGPoint) {
        let ki = keycapInset(press)
        let tv0 = sv0 + ki.top
        let tv1 = sv1 - ki.bottom
        return (
            KeyboardLayout.screenQuadPoint(su: su0 + ki.side, sv: tv0),
            KeyboardLayout.screenQuadPoint(su: su1 - ki.side, sv: tv0),
            KeyboardLayout.screenQuadPoint(su: su1 - ki.side, sv: tv1),
            KeyboardLayout.screenQuadPoint(su: su0 + ki.side, sv: tv1)
        )
    }

    private static func keycapTopCenter(
        su0: CGFloat,
        su1: CGFloat,
        sv0: CGFloat,
        sv1: CGFloat,
        press: CGFloat
    ) -> CGPoint {
        let q = keycapTopQuad(su0: su0, su1: su1, sv0: sv0, sv1: sv1, press: press)
        return CGPoint(
            x: (q.tl.x + q.tr.x + q.br.x + q.bl.x) * 0.25,
            y: (q.tl.y + q.tr.y + q.br.y + q.bl.y) * 0.25
        )
    }

    /// Draws the 3D mechanical keycap outer skirt/side-wall, inset sculpted top face, and subtle top-back rim highlight.
    private static func drawKeycap(
        in ctx: CGContext,
        path: CGPath,
        su0: CGFloat,
        su1: CGFloat,
        sv0: CGFloat,
        sv1: CGFloat,
        fill: RGBA,
        press: CGFloat,
        border: CGColor,
        borderWidth: CGFloat = 0.65
    ) {
        let lum = 0.2126 * fill.r + 0.7152 * fill.g + 0.0722 * fill.b
        let dark = lum < 0.45
        // Dark caps get a subtly lifted top face so the 3D step reads crisply on dark themes.
        let top = dark ? fill.blended(with: RGBA(1, 1, 1, fill.a), t: 0.10) : fill
        let skirt = fill.blended(with: RGBA(0, 0, 0, fill.a), t: dark ? 0.30 : 0.24)

        skirt.setFill(in: ctx)
        ctx.setStrokeColor(border)
        ctx.setLineWidth(borderWidth)
        ctx.addPath(path)
        ctx.drawPath(using: .fillStroke)

        let q = keycapTopQuad(su0: su0, su1: su1, sv0: sv0, sv1: sv1, press: press)
        top.setFill(in: ctx)
        ctx.addPath(roundedQuadPath(tl: q.tl, tr: q.tr, br: q.br, bl: q.bl, radius: 1.2))
        ctx.fillPath()

        ctx.setStrokeColor(red: 1, green: 1, blue: 1, alpha: dark ? 0.18 : 0.56)
        ctx.setLineWidth(0.55)
        ctx.move(to: CGPoint(x: q.tl.x + 0.4, y: q.tl.y + 0.35))
        ctx.addLine(to: CGPoint(x: q.tr.x - 0.4, y: q.tr.y + 0.35))
        ctx.strokePath()
    }

    private struct KeyboardMarquee {
        let phase: CGFloat
        let mode: KeyboardMarqueeMode
        let color: RGBA
        let start: CGPoint
        let end: CGPoint
        let center: CGPoint
        let dx: CGFloat
        let dy: CGFloat
        let halfW: CGFloat
        let halfH: CGFloat
        let lengthSquared: CGFloat

        init(phase: CGFloat, mode: KeyboardMarqueeMode, color: RGBA, start: CGPoint, end: CGPoint) {
            self.phase = phase
            self.mode = mode
            self.color = color
            self.start = start
            self.end = end
            self.center = CGPoint(x: (start.x + end.x) * 0.5, y: (start.y + end.y) * 0.5)
            dx = end.x - start.x
            dy = end.y - start.y
            halfW = max(1, abs(dx) * 0.5)
            halfH = max(1, abs(dy) * 0.5)
            lengthSquared = max(1, dx * dx + dy * dy)
        }

        func illumination(at pt: CGPoint) -> CGFloat {
            switch mode {
            case .sweep, .all:
                let t = ((pt.x - start.x) * dx + (pt.y - start.y) * dy) / lengthSquared
                return wave(at: max(0, min(1, t)), falloff: 0.125)
            case .loop:
                let nx = (pt.x - center.x) / halfW
                let ny = (pt.y - center.y) / halfH
                let ang = atan2(ny, nx)
                var u = (ang / (.pi * 2.0)).truncatingRemainder(dividingBy: 1.0)
                if u < 0 { u += 1.0 }
                let radial = min(1.0, hypot(nx, ny))
                let rimBias = 0.55 + 0.45 * radial
                return wave(at: u, falloff: 0.16) * rimBias
            case .ripple:
                let nx = (pt.x - center.x) / halfW
                let ny = (pt.y - center.y) / halfH
                let r = min(1.0, hypot(nx, ny) * 0.78)
                return wave(at: r, falloff: 0.15)
            }
        }

        func wave(at t: CGFloat, falloff: CGFloat = 0.125) -> CGFloat {
            let distance = phase - t
            return exp(-(distance < 0 ? distance + 1 : distance) / falloff)
        }
    }

    private static func drawMarquee(_ light: KeyboardMarquee, in ctx: CGContext, clippedTo deck: CGPath) {
        ctx.saveGState()
        ctx.addPath(deck)
        ctx.clip()
        switch light.mode {
        case .sweep, .all:
            let colors = marqueeStops.map { stop in
                light.color.withAlpha(light.wave(at: stop) * 200.0 / 255.0).cgColor
            }
            if let band = CGGradient(colorsSpace: sharedRGBSpace, colors: colors as CFArray, locations: marqueeStops) {
                ctx.drawLinearGradient(band, start: light.start, end: light.end,
                                       options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            let head = CGPoint(x: light.start.x + light.dx * light.phase, y: light.start.y + light.dy * light.phase)
            drawRadialGlow(in: ctx, center: head, radius: 44.0,
                           color: RGBA(240.0 / 255.0, 252.0 / 255.0, 1.0, 150.0 / 255.0))
        case .loop:
            let theta = light.phase * .pi * 2.0
            let orbitPt = CGPoint(
                x: light.center.x + cos(theta) * light.halfW * 0.78,
                y: light.center.y + sin(theta) * light.halfH * 0.78
            )
            let tailPt = CGPoint(
                x: light.center.x + cos(theta - 0.55) * light.halfW * 0.76,
                y: light.center.y + sin(theta - 0.55) * light.halfH * 0.76
            )
            drawRadialGlow(in: ctx, center: tailPt, radius: 52.0,
                           color: light.color.withAlpha(0.55))
            drawRadialGlow(in: ctx, center: orbitPt, radius: 44.0,
                           color: RGBA(240.0 / 255.0, 252.0 / 255.0, 1.0, 0.58))
        case .ripple:
            let rMax = hypot(light.halfW, light.halfH) * 1.15
            let ringR = max(6.0, light.phase * rMax)
            drawRadialGlow(in: ctx, center: light.center, radius: ringR + 28.0,
                           color: light.color.withAlpha(0.32 * (1.0 - light.phase * 0.45)))
            ctx.saveGState()
            ctx.setStrokeColor(light.color.withAlpha(0.75 * (1.0 - light.phase * 0.35)).cgColor)
            ctx.setLineWidth(14.0)
            ctx.strokeEllipse(in: CGRect(
                x: light.center.x - ringR,
                y: light.center.y - ringR * (light.halfH / light.halfW),
                width: ringR * 2.0,
                height: ringR * 2.0 * (light.halfH / light.halfW)
            ))
            ctx.restoreGState()
        }
        ctx.restoreGState()
    }

    // MARK: - Tail

    static func tailCurve(_ physics: CatPhysics, coat: CatCoatTheme = .classicBlack)
        -> (root: CGPoint, control1: CGPoint, control2: CGPoint, tip: CGPoint) {
        let seatX = CatPhysics.seatAnchor.x + physics.bodyShiftX.value
        let scruff = max(0, min(1, physics.scruffDrag.value))
        let lie = max(0, min(1, physics.lieIntensity.value))
        let lieS = lie * lie * (3.0 - 2.0 * lie)
        let seatY = CatPhysics.seatAnchor.y - scruff * 22.0 + lieS * 10.0
        let p = physics.tailPhase
        let hunt = max(0, min(1, physics.huntIntensity.value))
        let agility = max(0, min(1, physics.tailAgility.value))
        let wag1 = sin(p) * (8.0 + hunt * 5.5 + agility * 4.0)
        let wag2 = cos(p * 1.3) * (6.0 + hunt * 4.5 + agility * 3.5)
        // Tail drops lower & swishes tautly when stalking/hunting!
        let huntDrop = hunt * 14.0

        // Wide coats push the sleeping wrapped tail outward so chonky hips never swallow or clip the curled tail!
        let wrapOutX: CGFloat
        switch coat {
        case .goldenDatou:    wrapOutX = 11.5
        case .ragdollTagore:  wrapOutX = 4.0
        case .chinchillaYige: wrapOutX = 2.5
        default:              wrapOutX = 0.0
        }

        // Signature low sweep out to the right, then playful upward curl at the tip!
        let baseRoot = CGPoint(x: seatX + 34 + wrapOutX * 0.45, y: seatY - 6)
        let reach = max(0, min(1, physics.tailTyping.value))
        let target = physics.tailTip.point
        let flickScale = (1.0 - reach) * (1.0 - lieS)
        let fx = physics.tailFlick.point.x * flickScale
        let fy = physics.tailFlick.point.y * flickScale
        let curl = physics.tailCurl.value * flickScale
        let baseC1 = CGPoint(x: seatX + 64 + wrapOutX * 0.45 + 12 * reach + fx * 0.25, y: seatY + 2 + wag1 * 0.35 + huntDrop * 0.4 - 18 * reach + fy * 0.22 + curl * 0.35)
        let idleC2 = CGPoint(x: seatX + 66 + wrapOutX * 0.35 + wag2 * 0.4 + fx * 0.65 - curl * 0.45, y: seatY - 26 + wag1 * 0.7 + huntDrop + fy * 0.60 - curl * 0.55)
        let idleTip = CGPoint(x: seatX + 91 + wrapOutX * 0.35 + wag2 * 0.5 + fx, y: seatY - 30 + wag1 * 0.85 + huntDrop + fy)
        let baseC2 = CGPoint(x: idleC2.x + (target.x + 24 - idleC2.x) * reach, y: idleC2.y + (target.y - 30 - idleC2.y) * reach)
        let baseTip = CGPoint(x: idleTip.x + (target.x - idleTip.x) * reach, y: idleTip.y + (target.y - idleTip.y) * reach)

        // When curling up to sleep, tail sweeps smoothly around the front to wrap cozily around the cat ball!
        let wagDamp: CGFloat = physics.sleepiness >= 0.98 ? 0 : (1.0 - min(1.0, max(0.0, (physics.sleepiness - 0.83) / 0.15)))
        let sleepWag = sin(p * 0.6) * 2.0 * wagDamp
        let wrapRoot = CGPoint(x: seatX + 40.0 + wrapOutX, y: seatY - 2)
        let wrapC1 = CGPoint(x: seatX + 54.0 + wrapOutX, y: seatY + 13)
        let wrapC2 = CGPoint(x: seatX + 14.0 + wrapOutX * 0.45, y: seatY + 17)
        let wrapTip = CGPoint(x: seatX - 28.0, y: seatY + 8 + sleepWag)

        let root = CGPoint(x: baseRoot.x + (wrapRoot.x - baseRoot.x) * lieS, y: baseRoot.y + (wrapRoot.y - baseRoot.y) * lieS)
        let c1 = CGPoint(x: baseC1.x + (wrapC1.x - baseC1.x) * lieS, y: baseC1.y + (wrapC1.y - baseC1.y) * lieS)
        let c2 = CGPoint(x: baseC2.x + (wrapC2.x - baseC2.x) * lieS, y: baseC2.y + (wrapC2.y - baseC2.y) * lieS)
        let tip = CGPoint(x: baseTip.x + (wrapTip.x - baseTip.x) * lieS, y: baseTip.y + (wrapTip.y - baseTip.y) * lieS)

        if physics.mirrorTail {
            let mirrorX: (CGPoint) -> CGPoint = { CGPoint(x: 2.0 * seatX - $0.x, y: $0.y) }
            return (mirrorX(root), mirrorX(c1), mirrorX(c2), mirrorX(tip))
        }
        return (root, c1, c2, tip)
    }

    private static func drawTail(in ctx: CGContext, physics: CatPhysics, coat: CatCoatTheme, outlineOnly: Bool = false) {
        let (root, c1, c2, tip) = tailCurve(physics, coat: coat)
        let lie = max(0, min(1, physics.lieIntensity.value))
        let lieS = lie * lie * (3.0 - 2.0 * lie)

        ctx.saveGState()
        if outlineOnly {
            blackOutlineRGBA.setStroke(in: ctx)
            ctx.setLineWidth(11.0 + blackOutlineWidth * 2.0)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.move(to: root)
            ctx.addCurve(to: tip, control1: c1, control2: c2)
            ctx.strokePath()
            ctx.restoreGState()
            return
        }
        let baseTailColor: RGBA = (coat == .ragdollTagore) ? RGBA.hex(0x251B16) : earTailRGBA(coat)
        baseTailColor.setStroke(in: ctx)
        let tailWidth: CGFloat
        switch coat {
        case .chinchillaYige: tailWidth = 16.2
        case .ragdollTagore:  tailWidth = 15.2
        case .goldenDatou:    tailWidth = 14.4
        case .exoticMimi:     tailWidth = 13.8
        case .silverShaded:   tailWidth = 13.0
        case .silverWuhua:    tailWidth = 11.4
        case .munchkinDobby:  tailWidth = 11.2
        case .tabbyNaonao:    tailWidth = 9.8
        case .siamese:        tailWidth = 9.5
        case .tabbyMittens:   tailWidth = 9.2
        default:              tailWidth = 11.0
        }
        ctx.setLineWidth(tailWidth)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.move(to: root)
        ctx.addCurve(to: tip, control1: c1, control2: c2)
        let tailLine = patterned(coat) ? ctx.path : nil
        ctx.strokePath()
        // Crisp upper separation rim on wrapped sleeping tail so it stands out cleanly against the curled torso!
        if lieS > 0.35 {
            let rAlpha = min(1.0, (lieS - 0.35) / 0.45) * 0.72
            let rimCol = (coat == .siamese) ? siameseCreaseRGBA : creaseRGBA(coat)
            let dir: CGFloat = physics.mirrorTail ? -1.0 : 1.0
            ctx.saveGState()
            rimCol.withAlpha(rAlpha).setStroke(in: ctx)
            ctx.setLineWidth(1.45)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: root.x - 4 * dir, y: root.y - 3))
            ctx.addCurve(
                to: CGPoint(x: tip.x + 2 * dir, y: tip.y - 4.5),
                control1: CGPoint(x: c1.x - 6 * dir, y: c1.y - 5.5),
                control2: CGPoint(x: c2.x, y: c2.y - 5.5)
            )
            ctx.strokePath()
            ctx.restoreGState()
        }
        if patterned(coat), let line = tailLine {
            ctx.saveGState()
            ctx.addPath(line.copy(strokingWithWidth: tailWidth, lineCap: .round, lineJoin: .round, miterLimit: 10))
            ctx.clip()
            let ringPositions: [CGFloat]
            if coat == .exoticMimi {
                RGBA.hex(0x1F1A15, 0.90).setStroke(in: ctx)
                ringPositions = exoticMimiTailRings
            } else if coat == .tabbyNaonao {
                RGBA.hex(0x1D1915, 0.86).setStroke(in: ctx)
                ringPositions = naonaoTailRings
            } else if coat == .tabbyMittens {
                RGBA.hex(0x181716, 0.85).setStroke(in: ctx)
                ringPositions = tabbyTailRings
            } else if coat == .munchkinDobby {
                RGBA.hex(0x45423E, 0.86).setStroke(in: ctx)
                ringPositions = dobbyTailRings
            } else if coat == .chinchillaYige || coat == .goldenDatou || coat == .ragdollTagore {
                // Ringless Persian plume (Yige), solid golden-to-espresso tip (Datou), and seal-brown brush tail (Tagore)
                ringPositions = []
            } else if coat == .silverWuhua {
                RGBA.hex(0x888E96, 0.38).setStroke(in: ctx)
                ringPositions = wuhuaTailRings
            } else if coat == .silverShaded {
                RGBA.hex(0x6D737B, 0.46).setStroke(in: ctx)
                ringPositions = silverShadedTailRings
            } else {
                RGBA.hex(coat == .shorthair ? 0x55595A : 0xA57543, 0.50).setStroke(in: ctx)
                ringPositions = defaultTailRings
            }
            if !ringPositions.isEmpty {
                let ringWidth: CGFloat = coat == .exoticMimi ? 4.4 : ((coat == .tabbyMittens || coat == .tabbyNaonao) ? 3.8 : 3.6)
                ctx.setLineWidth(ringWidth); ctx.setLineCap(.butt)
                for t in ringPositions {
                    let u = 1-t
                    let p = CGPoint(x: u*u*u*root.x + 3*u*u*t*c1.x + 3*u*t*t*c2.x + t*t*t*tip.x,
                                    y: u*u*u*root.y + 3*u*u*t*c1.y + 3*u*t*t*c2.y + t*t*t*tip.y)
                    let dx = 3*u*u*(c1.x-root.x)+6*u*t*(c2.x-c1.x)+3*t*t*(tip.x-c2.x)
                    let dy = 3*u*u*(c1.y-root.y)+6*u*t*(c2.y-c1.y)+3*t*t*(tip.y-c2.y)
                    let length = max(0.001, hypot(dx,dy)), nx = -dy/length*9.5, ny = dx/length*9.5
                    ctx.move(to: CGPoint(x:p.x+nx,y:p.y+ny)); ctx.addLine(to: CGPoint(x:p.x-nx,y:p.y-ny)); ctx.strokePath()
                }
            }
            if coat == .chinchillaYige {
                // Soft frosty plume highlight + smoky silver Persian tail tip (#8C94A0, zero tabby rings!)
                RGBA.hex(0xF2F5F8, 0.50).setStroke(in: ctx)
                ctx.setLineWidth(tailWidth * 0.42)
                ctx.setLineCap(.round)
                ctx.move(to: root)
                ctx.addCurve(to: tip, control1: CGPoint(x: c1.x, y: c1.y + 3.0), control2: CGPoint(x: c2.x, y: c2.y + 3.0))
                ctx.strokePath()
                drawRadialGlow(in: ctx, center: tip, radius: tailWidth * 1.15, color: RGBA.hex(0x8C94A0, 0.72))
            } else if coat == .ragdollTagore {
                // Deep velvety seal-brown brush tip (#16110F)
                drawRadialGlow(in: ctx, center: tip, radius: tailWidth * 1.20, color: RGBA.hex(0x16110F, 0.85))
            } else if coat == .goldenDatou {
                // Soft golden-tipped upper shading + bold solid espresso-black rounded tip (#1B1714, capR = tailWidth * 0.66)
                drawRadialGlow(in: ctx, center: tip, radius: tailWidth * 0.96, color: RGBA.hex(0x6B553E, 0.42))
            }
            if isCustomHomeCat(coat) {
                let tipRGBA: RGBA
                let capScale: CGFloat
                switch coat {
                case .exoticMimi:     tipRGBA = RGBA.hex(0x1F1A15, 0.95); capScale = 0.64
                case .tabbyNaonao:    tipRGBA = RGBA.hex(0x191613, 0.93); capScale = 0.62
                case .tabbyMittens:   tipRGBA = RGBA.hex(0x181716, 0.92); capScale = 0.62
                case .chinchillaYige: tipRGBA = RGBA.hex(0x8C94A0, 0.68); capScale = 0.64
                case .munchkinDobby:  tipRGBA = RGBA.hex(0x3B3732, 0.90); capScale = 0.62
                case .goldenDatou:    tipRGBA = RGBA.hex(0x1B1714, 0.98); capScale = 0.66
                case .ragdollTagore:  tipRGBA = RGBA.hex(0x16110F, 0.96); capScale = 0.65
                case .silverWuhua:    tipRGBA = RGBA.hex(0x787E87, 0.48); capScale = 0.62
                default:              tipRGBA = RGBA.hex(0x636870, 0.55); capScale = 0.62
                }
                tipRGBA.setFill(in: ctx)
                let capR = tailWidth * capScale
                ctx.fillEllipse(in: CGRect(x: tip.x - capR, y: tip.y - capR, width: capR * 2, height: capR * 2))
            }
            ctx.restoreGState()
        }
        ctx.restoreGState()
    }

    // MARK: - Unified C1-Continuous Cat Silhouette (Crown -> Cheeks -> Plush Neck -> Pear Hips)

    private static func drawUnifiedSilhouette(
        in ctx: CGContext,
        seatX: CGFloat,
        seatY: CGFloat,
        headCenter: CGPoint,
        breath: CGFloat,
        physics: CatPhysics,
        coat: CatCoatTheme,
        outlineOnly: Bool = false
    ) {
        let yaw = physics.headYaw.value
        let pitch = physics.headPitch.value
        let hTilt = physics.headTilt.value
        let bTilt = physics.bodyTilt.value

        let cH = cos(hTilt), sH = sin(hTilt)
        func H(_ lx: CGFloat, _ ly: CGFloat) -> CGPoint {
            CGPoint(
                x: headCenter.x + lx * cH - ly * sH,
                y: headCenter.y + lx * sH + ly * cH
            )
        }

        let cB = cos(bTilt), sB = sin(bTilt)
        let lie = max(0, min(1, physics.lieIntensity.value))
        let lieS = lie * lie * (3.0 - 2.0 * lie)
        let sy = physics.bodySquash.value * (1.0 - lieS * 0.42)
        let sx = (1.0 + (1.0 - physics.bodySquash.value) * 0.55) * (1.0 + lieS * 0.03)
        func B(_ lx: CGFloat, _ ly: CGFloat) -> CGPoint {
            let rx = lx * sx
            let ry = ly * sy
            return CGPoint(
                x: seatX + rx * cB - ry * sB,
                y: seatY + rx * sB + ry * cB
            )
        }

        let isSiamese = (coat == .siamese)
        let isExotic = (coat == .exoticMimi)
        let isChubby = (coat == .silverShaded)
        let isNaonao = (coat == .tabbyNaonao)
        let isSlim = (coat == .tabbyMittens)
        let isYige = (coat == .chinchillaYige)
        let isDobby = (coat == .munchkinDobby)
        let isDatou = (coat == .goldenDatou)
        let isTagore = (coat == .ragdollTagore)
        let snackPuff = max(0, min(1, physics.snackCheekPuff))
        let cheekPuffExpand = snackPuff * 4.5
        let cheekShift = yaw * 3.0
        let crownDrop = pitch * 2.0

        let baseCheekHalfW: CGFloat
        let crownCtrlW: CGFloat
        let crownBaseY: CGFloat
        let baseCheekY: CGFloat
        let neckPinchX: CGFloat
        let baseNeckCtrlY: CGFloat
        let hipHalfW: CGFloat
        let waistCtrlW: CGFloat
        let waistCtrlY: CGFloat
        let botOuterW: CGFloat
        let botInnerW: CGFloat
        let botHalfW: CGFloat
        let botY: CGFloat

        switch coat {
        case .chinchillaYige:
            baseCheekHalfW = 49.4; crownCtrlW = 32.8; crownBaseY = -28.0; baseCheekY = 7.8
            neckPinchX = -0.6; baseNeckCtrlY = 27.2; hipHalfW = 52.8; waistCtrlW = 55.8
            waistCtrlY = -46.0; botOuterW = 50.4; botInnerW = 38.4; botHalfW = 26.2; botY = 12.0
        case .munchkinDobby:
            baseCheekHalfW = 44.8; crownCtrlW = 27.6; crownBaseY = -28.8; baseCheekY = 6.2
            neckPinchX = 2.2; baseNeckCtrlY = 25.0; hipHalfW = 49.2; waistCtrlW = 50.4
            waistCtrlY = -41.5; botOuterW = 47.2; botInnerW = 36.2; botHalfW = 25.0; botY = 14.2
        case .goldenDatou:
            baseCheekHalfW = 52.0; crownCtrlW = 33.8; crownBaseY = -31.2; baseCheekY = 8.8
            neckPinchX = -0.8; baseNeckCtrlY = 27.5; hipHalfW = 60.5; waistCtrlW = 63.5
            waistCtrlY = -44.5; botOuterW = 57.5; botInnerW = 44.0; botHalfW = 30.5; botY = 12.0
        case .ragdollTagore:
            baseCheekHalfW = 48.0; crownCtrlW = 29.8; crownBaseY = -29.6; baseCheekY = 7.2
            neckPinchX = 0.6; baseNeckCtrlY = 26.8; hipHalfW = 51.8; waistCtrlW = 53.8
            waistCtrlY = -46.5; botOuterW = 49.0; botInnerW = 37.5; botHalfW = 25.6; botY = 12.0
        case .exoticMimi:
            baseCheekHalfW = 50.2; crownCtrlW = 33.5; crownBaseY = -27.5; baseCheekY = 8.2
            neckPinchX = 0.4; baseNeckCtrlY = 26.8; hipHalfW = 53.6; waistCtrlW = 56.8
            waistCtrlY = -46.0; botOuterW = 51.2; botInnerW = 39.2; botHalfW = 26.8; botY = 12.0
        case .silverShaded:
            baseCheekHalfW = 48.5; crownCtrlW = 30.5; crownBaseY = -30.5; baseCheekY = 7.8
            neckPinchX = 0.4; baseNeckCtrlY = 26.5; hipHalfW = 56.5; waistCtrlW = 59.5
            waistCtrlY = -46.0; botOuterW = 53.5; botInnerW = 41.0; botHalfW = 28.0; botY = 12.0
        case .silverWuhua:
            baseCheekHalfW = 45.4; crownCtrlW = 27.8; crownBaseY = -30.2; baseCheekY = 6.8
            neckPinchX = 2.6; baseNeckCtrlY = 25.5; hipHalfW = 47.5; waistCtrlW = 49.5
            waistCtrlY = -48.0; botOuterW = 45.5; botInnerW = 34.5; botHalfW = 23.5; botY = 12.0
        case .tabbyNaonao:
            baseCheekHalfW = 37.8; crownCtrlW = 22.8; crownBaseY = -28.0; baseCheekY = 5.2
            neckPinchX = 4.2; baseNeckCtrlY = 24.5; hipHalfW = 48.2; waistCtrlW = 47.6
            waistCtrlY = -44.0; botOuterW = 45.2; botInnerW = 34.6; botHalfW = 23.6; botY = 12.0
        case .tabbyMittens:
            baseCheekHalfW = 38.6; crownCtrlW = 23.5; crownBaseY = -30.0; baseCheekY = 4.2
            neckPinchX = 5.6; baseNeckCtrlY = 24.0; hipHalfW = 41.8; waistCtrlW = 42.0
            waistCtrlY = -48.0; botOuterW = 39.0; botInnerW = 30.0; botHalfW = 20.5; botY = 12.0
        case .siamese:
            baseCheekHalfW = 42.5; crownCtrlW = 25.0; crownBaseY = -29.5; baseCheekY = 6.5
            neckPinchX = 6.5; baseNeckCtrlY = 27.5; hipHalfW = 44.5; waistCtrlW = 41.0
            waistCtrlY = -50.0; botOuterW = 42.0; botInnerW = 32.0; botHalfW = 22.0; botY = 12.0
        default:
            baseCheekHalfW = 42.5; crownCtrlW = 26.0; crownBaseY = -30.0; baseCheekY = 5.0
            neckPinchX = 2.5; baseNeckCtrlY = 24.0; hipHalfW = 49.0; waistCtrlW = 51.5
            waistCtrlY = -48.0; botOuterW = 47.0; botInnerW = 36.0; botHalfW = 24.0; botY = 12.0
        }

        let cheekHalfW: CGFloat = baseCheekHalfW + cheekPuffExpand
        let cheekY: CGFloat = baseCheekY + snackPuff * 1.4
        let neckCtrlY: CGFloat = baseNeckCtrlY + snackPuff * 1.2
        let leftCheekX: CGFloat = -cheekHalfW + cheekShift * 0.4
        let rightCheekX: CGFloat = cheekHalfW + cheekShift * 0.4

        // ONE single tangent-continuous closed cubic Bezier path — mathematically impossible to form any ledge or protrusion!
        let crown  = H(cheekShift * 0.2, crownBaseY + crownDrop)
        let rCheek = H(rightCheekX, cheekY)
        let rHip   = B(hipHalfW, -14)
        let rBot   = B(botHalfW, botY)
        let lBot   = B(-botHalfW, botY)
        let lHip   = B(-hipHalfW, -14)
        let lCheek = H(leftCheekX, cheekY)

        let cheekCtrlTopY: CGFloat = (isExotic || isYige) ? -11.8 : (isDatou ? -12.6 : (isSiamese ? -13.0 : -14.0))
        let path = CGMutablePath()
        path.move(to: crown)
        path.addCurve(to: rCheek, control1: H(crownCtrlW + cheekShift * 0.3, crownBaseY + crownDrop), control2: H(rightCheekX + 1.5, cheekCtrlTopY))
        path.addCurve(to: rHip,   control1: H(rightCheekX - neckPinchX, neckCtrlY), control2: B(waistCtrlW, waistCtrlY + breath * 0.5))
        path.addCurve(to: rBot,   control1: B(botOuterW, 5), control2: B(botInnerW, botY))
        path.addLine(to: lBot)
        path.addCurve(to: lHip,   control1: B(-botInnerW, botY), control2: B(-botOuterW, 5))
        path.addCurve(to: lCheek, control1: B(-waistCtrlW, waistCtrlY + breath * 0.5), control2: H(leftCheekX + neckPinchX, neckCtrlY))
        path.addCurve(to: crown,  control1: H(leftCheekX - 1.5, cheekCtrlTopY), control2: H(-crownCtrlW + cheekShift * 0.3, crownBaseY + crownDrop))
        path.closeSubpath()

        if outlineOnly {
            ctx.saveGState()
            blackOutlineRGBA.setStroke(in: ctx)
            ctx.setLineWidth(blackOutlineWidth * 2.0)
            ctx.setLineJoin(.round)
            ctx.setLineCap(.round)
            ctx.addPath(path)
            ctx.strokePath()
            ctx.translateBy(x: seatX, y: seatY)
            ctx.rotate(by: bTilt)
            ctx.scaleBy(x: sx, y: sy)
            ctx.strokeEllipse(in: CGRect(x: -35.0, y: 3.0, width: 17.0, height: 11.0))
            if physics.hindFootActive.value < 0.35 {
                ctx.strokeEllipse(in: CGRect(x: 18.0, y: 4.5, width: 17.0, height: 12.5))
            }
            ctx.restoreGState()
            return
        }

        // Longhair cheek fur tufts (behind/overlapping outer cheek silhouette for Persian Chinchilla Yige & Ragdoll Tagore!)
        if isYige || isTagore {
            ctx.saveGState()
            let tuftFill: RGBA = isYige ? RGBA.hex(0xDCE1E7) : RGBA.hex(0x9C8774)
            let tuftRim: RGBA = isYige ? RGBA.hex(0x9099A6, 0.45) : RGBA.hex(0x463326, 0.45)
            let reachX: CGFloat = isYige ? 53.8 : 51.5
            let tuftConfigs: [(yTop: CGFloat, yTip: CGFloat, yBot: CGFloat, tipScale: CGFloat)] = isYige
                ? [(1.5, 6.2, 10.0, 0.96), (7.5, 13.0, 16.8, 1.00), (14.2, 19.8, 22.8, 0.93)]
                : [(3.5, 8.8, 12.6, 0.98), (10.5, 16.2, 19.6, 1.00), (16.8, 21.8, 24.4, 0.92)]
            for sign: CGFloat in [-1, 1] {
                let cheekEdgeX = sign * cheekHalfW + cheekShift * 0.4
                let sideReach = sign * (reachX + cheekPuffExpand * 0.6) + cheekShift * 0.4
                for tc in tuftConfigs {
                    let tuft = CGMutablePath()
                    let p0 = H(cheekEdgeX - sign * 3.0, tc.yTop)
                    let pTip = H(cheekEdgeX + (sideReach - cheekEdgeX) * tc.tipScale, tc.yTip)
                    let p2 = H(cheekEdgeX - sign * 2.5, tc.yBot)
                    tuft.move(to: p0)
                    tuft.addQuadCurve(to: pTip, control: H(cheekEdgeX + sign * 3.0, tc.yTop + 1.4))
                    tuft.addQuadCurve(to: p2, control: H(cheekEdgeX + sign * 2.2, tc.yBot + 0.6))
                    tuft.closeSubpath()
                    tuftFill.setFill(in: ctx)
                    ctx.addPath(tuft)
                    ctx.fillPath()
                    tuftRim.setStroke(in: ctx)
                    ctx.setLineWidth(0.95)
                    ctx.addPath(tuft)
                    ctx.strokePath()
                }
            }
            ctx.restoreGState()
        }

        ctx.saveGState()
        if coat != .siamese {
            let bodyGrad: CGGradient?
            switch coat {
            case .silverWuhua:    bodyGrad = wuhuaBodyGradient
            case .silverShaded:   bodyGrad = silverShadedBodyGradient
            case .exoticMimi:     bodyGrad = exoticMimiBodyGradient
            case .tabbyNaonao:    bodyGrad = tabbyNaonaoBodyGradient
            case .chinchillaYige: bodyGrad = chinchillaYigeBodyGradient
            case .munchkinDobby:  bodyGrad = munchkinDobbyBodyGradient
            case .goldenDatou:    bodyGrad = goldenDatouBodyGradient
            case .ragdollTagore:  bodyGrad = ragdollTagoreBodyGradient
            default:              bodyGrad = nil
            }
            if let grad = bodyGrad {
                ctx.saveGState()
                ctx.addPath(path)
                ctx.clip()
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: seatX, y: headCenter.y - 34),
                    end: CGPoint(x: seatX, y: seatY + 18),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
                ctx.restoreGState()
            } else {
                bodyRGBA(coat).setFill(in: ctx)
                ctx.addPath(path)
                ctx.fillPath()
            }
            if coat == .orangeWhite {
                // Overlap the matching fur colors at the ear/crown join so the
                // white torso underpaint cannot leave an antialiased seam.
                let join = CGMutablePath()
                join.move(to: lCheek)
                join.addCurve(to: crown, control1: H(leftCheekX - 1.5, -14), control2: H(-26 + cheekShift * 0.3, -30 + crownDrop))
                join.addCurve(to: rCheek, control1: H(26 + cheekShift * 0.3, -30 + crownDrop), control2: H(rightCheekX + 1.5, -14))
                earTailRGBA(coat).setStroke(in: ctx); ctx.setLineWidth(1.0); ctx.setLineCap(.round)
                ctx.addPath(join); ctx.strokePath()
            }
            if patterned(coat) {
                ctx.saveGState(); ctx.addPath(path); ctx.clip()
                drawCoatMarks(in: ctx, seatX: seatX, seatY: seatY, head: headCenter, cheekHalfW: cheekHalfW, physics: physics, coat: coat)
                // Yige: 5-7 V-layered #C6CDD6 chest fur strokes on the fluffy lion's ruff (fade out cleanly for sleepCurl > 0.50!)
                if isYige {
                    let ruffAlpha = max(0.0, 1.0 - max(0.0, (lieS - 0.50) / 0.28))
                    if ruffAlpha > 0.02 {
                        RGBA.hex(0xC6CDD6, 0.72 * ruffAlpha).setStroke(in: ctx)
                        ctx.setLineWidth(1.55)
                        ctx.setLineCap(.round)
                        ctx.setLineJoin(.round)
                        let vStrokes: [(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat)] = [
                            (-24.0, -55.0, 5.2, 6.0),
                            (-12.0, -49.0, 5.8, 6.8),
                            (  0.0, -46.0, 6.4, 7.5),
                            ( 12.0, -49.0, 5.8, 6.8),
                            ( 24.0, -55.0, 5.2, 6.0),
                            ( -7.0, -35.0, 5.2, 6.0),
                            (  7.0, -35.0, 5.2, 6.0)
                        ]
                        for vs in vStrokes {
                            let pL = B(vs.x - vs.w, vs.y)
                            let pM = B(vs.x, vs.y + vs.h)
                            let pR = B(vs.x + vs.w, vs.y)
                            ctx.move(to: pL)
                            ctx.addQuadCurve(to: pM, control: B(vs.x - vs.w * 0.45, vs.y + vs.h * 0.65))
                            ctx.addQuadCurve(to: pR, control: B(vs.x + vs.w * 0.45, vs.y + vs.h * 0.65))
                        }
                        ctx.strokePath()
                    }
                }
                // Tagore: lush snow-white heart-shaped chest ruff (x: -39..+39) with 5 feathered tips fading gently on deep sleep!
                if isTagore {
                    let ruffAlpha = max(0.0, 1.0 - max(0.0, (lieS - 0.45) / 0.35))
                    if ruffAlpha > 0.02 {
                        let ruff = CGMutablePath()
                        ruff.move(to: B(-39.0, -64.0))
                        ruff.addQuadCurve(to: B(-32.0, -44.0), control: B(-39.5, -52.0))
                        ruff.addQuadCurve(to: B(-21.0, -38.0), control: B(-28.0, -33.0))
                        ruff.addQuadCurve(to: B(-10.5, -31.0), control: B(-16.5, -26.5))
                        ruff.addQuadCurve(to: B(0.0, -24.0), control: B(-5.2, -23.0))
                        ruff.addQuadCurve(to: B(10.5, -31.0), control: B(5.2, -23.0))
                        ruff.addQuadCurve(to: B(21.0, -38.0), control: B(16.5, -26.5))
                        ruff.addQuadCurve(to: B(32.0, -44.0), control: B(28.0, -33.0))
                        ruff.addQuadCurve(to: B(39.0, -64.0), control: B(39.5, -52.0))
                        ruff.addQuadCurve(to: B(0.0, -76.0), control: B(20.0, -74.0))
                        ruff.addQuadCurve(to: B(-39.0, -64.0), control: B(-20.0, -74.0))
                        ruff.closeSubpath()
                        ctx.saveGState()
                        // Clip out head region so snow-white ruff never bleeds into dark mask/chin boundary!
                        let occ = CGMutablePath()
                        occ.addRect(CGRect(x: seatX - 180.0, y: seatY - 220.0, width: 360.0, height: 320.0))
                        let headXform = CGAffineTransform(translationX: headCenter.x, y: headCenter.y).rotated(by: hTilt)
                        occ.addEllipse(in: CGRect(x: -cheekHalfW * 0.96, y: -34.0, width: cheekHalfW * 1.92, height: 50.0), transform: headXform)
                        ctx.addPath(occ)
                        ctx.clip(using: .evenOdd)
                        RGBA.hex(0xFAF9F6, 0.96 * ruffAlpha).setFill(in: ctx)
                        ctx.addPath(ruff)
                        ctx.fillPath()
                        RGBA.hex(0xD8D0C6, 0.55 * ruffAlpha).setStroke(in: ctx)
                        ctx.setLineWidth(1.25)
                        ctx.addPath(ruff)
                        ctx.strokePath()
                        ctx.restoreGState()
                    }
                }
                if snackPuff > 0.05 && (coat == .silverShaded || coat == .silverWuhua || isYige || isDatou) {
                    // Extra plush cheek-pouch fullness when stuffing snacks in cheeks!
                    let pouchCol: RGBA = isDatou ? RGBA.hex(0xFBF8F1, 0.92 * snackPuff) : RGBA.hex(0xF8F7F3, 0.92 * snackPuff)
                    pouchCol.setFill(in: ctx)
                    for sign: CGFloat in [-1, 1] {
                        let pouchPt = H(sign * (38.0 + cheekPuffExpand * 0.55), 17.5)
                        let rxP: CGFloat = 13.5 + cheekPuffExpand * 0.55
                        let ryP: CGFloat = 10.5 + snackPuff * 1.5
                        ctx.fillEllipse(in: CGRect(x: pouchPt.x - rxP, y: pouchPt.y - ryP, width: rxP * 2, height: ryP * 2))
                    }
                }
                ctx.restoreGState()
            }
        } else {
            // Siamese warm oat-milk cream gradient + soft toasted back shading + 2.5D rotating seal-point face mask!
            ctx.addPath(path)
            ctx.clip()

            if let grad = siameseBodyGradient {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: seatX, y: headCenter.y - 34),
                    end: CGPoint(x: seatX, y: seatY + 18),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
            }

            // Soft toasted ear-base blend at top crown so espresso ears melt organically into cream head
            let yawRad = yaw * 0.50
            let pitchRad = pitch * 0.36
            ctx.saveGState()
            ctx.translateBy(x: headCenter.x, y: headCenter.y)
            ctx.rotate(by: hTilt)

            // 2.5D Rotating Seal-Point "挖煤" Face Mask (layered soft mocha halo + velvety seal-brown muzzle!)
            let maskCenter = projectHead3D(x: 0, y: 3.0, z: 27.0, yawRad: yawRad, pitchRad: pitchRad).pt
            let maskScaleX = max(0.76, cos(yawRad * 0.7))
            let maskScaleY = max(0.82, cos(pitchRad * 0.7))

            // Layer 1: Soft wide eye-and-cheek mocha mask halo (startRadius: 0 so there is NEVER a center hole!)
            ctx.saveGState()
            ctx.translateBy(x: maskCenter.x, y: maskCenter.y)
            ctx.scaleBy(x: maskScaleX * 1.24, y: maskScaleY * 0.88)
            if let maskGrad = siameseMaskGradient {
                ctx.drawRadialGradient(
                    maskGrad,
                    startCenter: .zero, startRadius: 0,
                    endCenter: .zero, endRadius: 31.5,
                    options: [.drawsBeforeStartLocation]
                )
            }
            ctx.restoreGState()

            // Layer 2: Soft warm cocoa muzzle depth below eyes
            let muzzleCenter = projectHead3D(x: 0, y: 7.5, z: 28.0, yawRad: yawRad, pitchRad: pitchRad).pt
            ctx.saveGState()
            ctx.translateBy(x: muzzleCenter.x, y: muzzleCenter.y)
            ctx.scaleBy(x: maskScaleX * 1.04, y: maskScaleY * 0.76)
            if let muzGrad = siameseMuzzleGradient {
                ctx.drawRadialGradient(
                    muzGrad,
                    startCenter: .zero, startRadius: 0,
                    endCenter: .zero, endRadius: 19.5,
                    options: [.drawsBeforeStartLocation]
                )
            }
            ctx.restoreGState()
            ctx.restoreGState()
        }
        ctx.restoreGState()

        // Ultra-soft plush rim on light, golden, pewter & seal-point bodies so they read crisply on bright desktops
        if coat == .siamese || coat == .silverShaded || coat == .silverWuhua || coat == .exoticMimi || isYige || isDobby || isDatou || isTagore {
            ctx.saveGState()
            let rimCol: RGBA
            switch coat {
            case .siamese:        rimCol = siameseOutlineRGBA
            case .exoticMimi:     rimCol = RGBA.hex(0x4A3C2F, 0.44)
            case .silverWuhua:    rimCol = RGBA.hex(0x9EA4AE, 0.46)
            case .chinchillaYige: rimCol = RGBA.hex(0x9099A6, 0.48)
            case .munchkinDobby:  rimCol = RGBA.hex(0x524D47, 0.45)
            case .goldenDatou:    rimCol = RGBA.hex(0x8D7050, 0.46)
            case .ragdollTagore:  rimCol = RGBA.hex(0x463326, 0.48)
            default:              rimCol = RGBA.hex(0x888F98, 0.45)
            }
            rimCol.setStroke(in: ctx)
            ctx.setLineWidth(1.05)
            ctx.addPath(path)
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Tucked hind paws peeking softly along bottom edge
        ctx.saveGState()
        ctx.translateBy(x: seatX, y: seatY)
        ctx.rotate(by: bTilt)
        ctx.scaleBy(x: sx, y: sy)
        ((isSlim || isNaonao) ? limbRGBA(coat) : pawRGBA(coat)).setFill(in: ctx)

        let leftHindX: CGFloat = isDatou ? -44.0 : (isChubby ? -41.0 : (isExotic ? -41.0 : (isYige ? -39.5 : (isTagore ? -38.5 : (isDobby ? -36.0 : (isSlim ? -31.5 : (isNaonao ? -35.0 : (isSiamese ? -31.0 : -35.0))))))))
        let hindW: CGFloat = isExotic ? 20.0 : (isDatou ? 19.6 : (isYige ? 18.8 : (isChubby ? 18.5 : (isTagore ? 17.6 : (isDobby ? 16.2 : (isNaonao ? 13.4 : (isSlim ? 14.0 : (isSiamese ? 15.5 : 17.0))))))))
        let rightHindX: CGFloat = isDatou ? 24.4 : (isChubby ? 22.5 : (isExotic ? 21.0 : (isYige ? 20.7 : (isTagore ? 20.9 : (isDobby ? 19.8 : (isSlim ? 17.5 : (isNaonao ? 21.6 : (isSiamese ? 15.5 : 18.0))))))))
        let leftHindY: CGFloat = isDobby ? 4.5 : (isSiamese ? 3.5 : 3.0)
        let leftHindH: CGFloat = isDobby ? 9.2 : (isSiamese ? 12.0 : 11.0)
        let rightHindY: CGFloat = isDobby ? 4.5 : ((coat == .classicBlack || isSiamese) ? 4.5 : 3.0)
        let rightHindH: CGFloat = isDobby ? 9.2 : ((coat == .classicBlack || isSiamese) ? 12.5 : 11.0)

        ctx.fillEllipse(in: CGRect(x: leftHindX, y: leftHindY, width: hindW, height: leftHindH))
        if physics.hindFootActive.value < 0.35 {
            ctx.fillEllipse(in: CGRect(x: rightHindX, y: rightHindY, width: hindW, height: rightHindH))
        }
        if isNaonao {
            // Dainty snow-white French-tip toes along the bottom edge of Naonao's golden-brown tucked hind paws!
            pawRGBA(coat).setFill(in: ctx)
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: leftHindX, y: leftHindY, width: hindW, height: leftHindH))
            ctx.clip()
            ctx.fillEllipse(in: CGRect(x: leftHindX + 1.5, y: leftHindY + leftHindH * 0.56, width: hindW - 3.0, height: leftHindH * 0.65))
            ctx.restoreGState()
            if physics.hindFootActive.value < 0.35 {
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: rightHindX, y: rightHindY, width: hindW, height: rightHindH))
                ctx.clip()
                ctx.fillEllipse(in: CGRect(x: rightHindX + 1.5, y: rightHindY + rightHindH * 0.56, width: hindW - 3.0, height: rightHindH * 0.65))
                ctx.restoreGState()
            }
        } else if isExotic || isDatou {
            // Subtle dark toe-cleft lines on Mimi's sandy-tan & Datou's golden bear-paw tucked hind paws!
            (isDatou ? RGBA.hex(0x4A3C2F, 0.72) : RGBA.hex(0x2B231D, 0.68)).setStroke(in: ctx)
            ctx.setLineWidth(1.1)
            ctx.setLineCap(.round)
            for dx: CGFloat in [-2.6, 2.6] {
                let lx = leftHindX + hindW * 0.5 + dx
                ctx.move(to: CGPoint(x: lx, y: leftHindY + 5.2))
                ctx.addLine(to: CGPoint(x: lx, y: leftHindY + leftHindH - 0.6))
                if physics.hindFootActive.value < 0.35 {
                    let rxH = rightHindX + hindW * 0.5 + dx
                    ctx.move(to: CGPoint(x: rxH, y: rightHindY + 5.2))
                    ctx.addLine(to: CGPoint(x: rxH, y: rightHindY + rightHindH - 0.6))
                }
            }
            ctx.strokePath()
        }

        // Subtle bottom rim highlights on tucked haunches
        if coat != .classicBlack {
            let rimRGBA = (coat == .siamese) ? siameseCreamRGBA.withAlpha(0.55) : creaseRGBA(coat).withAlpha(0.58)
            rimRGBA.setStroke(in: ctx)
            ctx.setLineWidth(1.3)
            ctx.setLineCap(.round)
            ctx.addArc(center: CGPoint(x: leftHindX + hindW * 0.5, y: leftHindY + leftHindH * 0.5), radius: 7.5, startAngle: 0.25, endAngle: .pi - 0.25, clockwise: false)
            ctx.strokePath()
            if physics.hindFootActive.value < 0.35 {
                ctx.addArc(center: CGPoint(x: rightHindX + hindW * 0.5, y: rightHindY + rightHindH * 0.5), radius: 7.5, startAngle: 0.25, endAngle: .pi - 0.25, clockwise: false)
                ctx.strokePath()
            }
        }
        ctx.restoreGState()
    }

    private static func drawCoatMarks(
        in ctx: CGContext,
        seatX: CGFloat,
        seatY: CGFloat,
        head: CGPoint,
        cheekHalfW: CGFloat,
        physics: CatPhysics,
        coat: CatCoatTheme
    ) {
        guard let pattern = preparedCoatPatterns[coat] else { return }
        let overlap = min(1, abs(physics.headYaw.value) * max(0, physics.headPitch.value))
        let coverage = overlap * overlap * (3 - 2 * overlap)
        // Drive torso squash, fade, and head occlusion from `lieIntensity` (not `sleepiness`, which snaps to 0 on wake)
        // so chest bibs/stripes never snap across the face while the head is still rising from a curled nap!
        let lie = max(0.0, min(1.0, physics.lieIntensity.value))
        let sleepCurl = lie * lie * (3.0 - 2.0 * lie)
        let torsoYScale = 1.0 - sleepCurl * 0.42

        // Hoist all per-cat trig & body squash factors once per frame (replaces ~350 trig/sqrt calls per cat!)
        let yawRad = physics.headYaw.value * 0.50
        let pitchRad = physics.headPitch.value * 0.36
        let cy = cos(yawRad), syYaw = sin(yawRad)
        let cp = cos(pitchRad), sp = sin(pitchRad)
        let cH = cos(physics.headTilt.value), sH = sin(physics.headTilt.value)

        let syBody = physics.bodySquash.value
        let sxBody = (1.0 + (1.0 - syBody) * 0.55) * (1.0 + sleepCurl * 0.03)
        let cB = cos(physics.bodyTilt.value), sB = sin(physics.bodyTilt.value)
        let sxBodyC = sxBody * cB
        let sxBodyS = sxBody * sB
        let syBodyC = syBody * cB
        let syBodyS = syBody * sB

        // Even-odd head occluder active while curled/transitioning (and extended down to head.y + 28 for Yige, Datou & Tagore!)
        // so torso ruff/chest marks ALWAYS stay strictly behind the head & dark mask boundary.
        let torsoHeadOccluder: CGMutablePath?
        if sleepCurl > 0.01 || coat == .ragdollTagore {
            let occ = CGMutablePath()
            occ.addRect(CGRect(x: seatX - 180.0, y: seatY - 220.0, width: 360.0, height: 320.0))
            let rx = cheekHalfW * 0.98
            let occHeight: CGFloat = (coat == .chinchillaYige || coat == .goldenDatou || coat == .ragdollTagore) ? 62.0 : 56.0
            let headXform = CGAffineTransform(translationX: head.x, y: head.y).rotated(by: physics.headTilt.value)
            occ.addEllipse(in: CGRect(x: -rx, y: -34.0, width: rx * 2.0, height: occHeight), transform: headXform)
            torsoHeadOccluder = occ
        } else {
            torsoHeadOccluder = nil
        }

        func buildMarkPath(_ pm: PreparedCoatMark) -> CGMutablePath {
            let mark = pm.mark
            let path = CGMutablePath()
            let pts = mark.points
            let depths = pm.depths

            if mark.head {
                if mark.skull {
                    for i in 0..<pts.count {
                        let local = pts[i]
                        let p = CGPoint(
                            x: head.x + local.x * cH - local.y * sH,
                            y: head.y + local.x * sH + local.y * cH
                        )
                        if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
                    }
                } else if !mark.clipToBib {
                    for i in 0..<pts.count {
                        let local = pts[i]
                        let depth = depths[i]
                        let x1 = local.x * cy + depth * syYaw
                        let z1 = -local.x * syYaw + depth * cy
                        let y2 = local.y * cp + z1 * sp
                        let p = CGPoint(
                            x: head.x + x1 * cH - y2 * sH,
                            y: head.y + x1 * sH + y2 * cH
                        )
                        if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
                    }
                } else {
                    let whiteSurface = (mark.rgb == 0xF2EEE4)
                    for i in 0..<pts.count {
                        let point = pts[i]
                        var lx = point.x
                        var ly = point.y
                        let lowerRim = min(1, max(0, (point.y - 20) / 6))
                        lx *= 1 - 0.5 * lowerRim * (1 - coverage)
                        if point.y > 20 { ly = 20 + (point.y - 20) * (0.75 + 0.25 * coverage) }
                        let depth: CGFloat
                        if coat == .orangeWhite {
                            let radius = max(0, 1 - (lx / 46) * (lx / 46) - (ly / 40) * (ly / 40))
                            let surface = whiteSurface ? radius * radius * (3 - 2 * radius) : sqrt(radius)
                            depth = 29.6 * surface
                        } else {
                            depth = 27.5
                        }
                        let x1 = lx * cy + depth * syYaw
                        let z1 = -lx * syYaw + depth * cy
                        let y2 = ly * cp + z1 * sp
                        let p = CGPoint(
                            x: head.x + x1 * cH - y2 * sH,
                            y: head.y + x1 * sH + y2 * cH
                        )
                        if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
                    }
                }
            } else {
                for i in 0..<pts.count {
                    let point = pts[i]
                    let ly = point.y * torsoYScale
                    let p = CGPoint(
                        x: seatX + point.x * sxBodyC - ly * syBodyS,
                        y: seatY + point.x * sxBodyS + ly * syBodyC
                    )
                    if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
                }
            }
            if mark.width == 0 { path.closeSubpath() }
            return path
        }

        var cachedBibPath: CGMutablePath? = nil
        for pm in pattern.marks {
            let mark = pm.mark
            if mark.clipToBib && coverage == 0 { continue }
            let sleepTorsoFade: CGFloat
            if mark.head {
                sleepTorsoFade = 1.0
            } else {
                sleepTorsoFade = pm.minY < -20
                    ? max(0.0, 1.0 - max(0.0, (sleepCurl - 0.55) / 0.35))
                    : max(0.25, 1.0 - sleepCurl * 0.55)
            }
            if sleepTorsoFade <= 0.01 { continue }
            ctx.saveGState()
            if !mark.head, let occ = torsoHeadOccluder {
                ctx.addPath(occ)
                ctx.clip(using: .evenOdd)
            }
            if mark.clipToBib, let bibIdx = pattern.bibIndex {
                if cachedBibPath == nil {
                    cachedBibPath = buildMarkPath(pattern.marks[bibIdx])
                }
                if let bibPath = cachedBibPath {
                    ctx.addPath(bibPath)
                    ctx.clip()
                }
            }
            let path = buildMarkPath(pm)
            let color = RGBA.hex(mark.rgb, mark.alpha * sleepTorsoFade)
            if mark.width == 0 {
                path.closeSubpath(); color.setFill(in: ctx); ctx.addPath(path); ctx.fillPath()
            } else {
                color.setStroke(in: ctx); ctx.setLineWidth(mark.width)
                ctx.setLineCap(.round); ctx.setLineJoin(.round); ctx.addPath(path); ctx.strokePath()
            }
            ctx.restoreGState()
        }
    }

    // MARK: - 3rd Key Hind Foot Easter Egg

    private static func drawHindFoot(in ctx: CGContext, seatX: CGFloat, seatY: CGFloat, physics: CatPhysics, coat: CatCoatTheme) {
        let hip = CGPoint(x: seatX + 26, y: seatY + 2)
        let target = physics.hindFoot.point
        let mid = CGPoint(
            x: (hip.x + target.x) * 0.5 + 10,
            y: (hip.y + target.y) * 0.5 - 8
        )

        drawLimb(
            in: ctx,
            start: hip,
            control: mid,
            end: target,
            startWidth: 15.0,
            endWidth: 12.0,
            outlineOnLeftSide: true,
            outlineAlpha: 0.85 * physics.hindFootActive.value,
            coat: coat
        )
    }

    // MARK: - 2.5D Spherical Head Projection Helper

    /// Projects a 3D point on the cat's head ellipsoid rotated by (yawRad, pitchRad)
    /// into 2D head-local coordinates — creating true Live2D-style 2.5D head turning!
    private static func projectHead3D(
        x: CGFloat, y: CGFloat, z: CGFloat,
        yawRad: CGFloat, pitchRad: CGFloat
    ) -> (pt: CGPoint, z: CGFloat) {
        // 1. Yaw around Y axis (positive yaw = turning right toward viewer's right)
        let cy = cos(yawRad)
        let sy = sin(yawRad)
        let x1 = x * cy + z * sy
        let z1 = -x * sy + z * cy

        // 2. Pitch around X axis (positive pitch = nodding down)
        let cp = cos(pitchRad)
        let sp = sin(pitchRad)
        let y2 = y * cp + z1 * sp
        let z2 = -y * sp + z1 * cp

        return (CGPoint(x: x1, y: y2), z2)
    }

    // MARK: - 2.5D Ears Layer (drawn behind unified silhouette so Siamese seal-point ears emerge organically!)

    private static func drawEarsLayer(
        in ctx: CGContext,
        center: CGPoint,
        physics: CatPhysics,
        coat: CatCoatTheme,
        outlineOnly: Bool = false
    ) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: physics.headTilt.value)

        let yawRad = physics.headYaw.value * 0.50
        let pitchRad = physics.headPitch.value * 0.36
        let fold = physics.earFold.value
        let twitch = physics.earTwitch.value * 0.045

        drawEar3D(in: ctx, isLeft: true, yawRad: yawRad, pitchRad: pitchRad, fold: fold, twitch: twitch, coat: coat, outlineOnly: outlineOnly)
        drawEar3D(in: ctx, isLeft: false, yawRad: yawRad, pitchRad: pitchRad, fold: fold, twitch: -twitch, coat: coat, outlineOnly: outlineOnly)

        ctx.restoreGState()
    }

    // MARK: - 2.5D Head Features (Luminous Eyes & Whiskers)

    private static func drawHeadFeatures(
        in ctx: CGContext,
        center: CGPoint,
        physics: CatPhysics,
        eyeTheme: EyeColorTheme,
        coat: CatCoatTheme
    ) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: physics.headTilt.value)

        let yaw = physics.headYaw.value      // -1 (left) .. +1 (right)
        let pitch = physics.headPitch.value  // -1 (up)   .. +1 (down)
        let yawRad = yaw * 0.50              // ~±28.5° authentic head turn
        let pitchRad = pitch * 0.36          // ~±20.5° authentic head nod

        let isSnackMunch = (physics.isSoloPlaying && physics.soloPlayKind == .snackMunch)
        let snackPuff = max(0, min(1, physics.snackCheekPuff))
        let munchMouthActive = isSnackMunch && physics.yawnAmount < 0.15

        // Soft rosy cheek blush ovals on puffed cheeks during Milkee's .snackMunch!
        if snackPuff > 0.04 {
            let blushAlpha = min(1.0, snackPuff * 1.35)
            for sign: CGFloat in [-1, 1] {
                let bPt = projectHead3D(x: sign * (27.5 + snackPuff * 1.8), y: 8.6, z: 25.2, yawRad: yawRad, pitchRad: pitchRad).pt
                ctx.saveGState()
                ctx.translateBy(x: bPt.x, y: bPt.y)
                RGBA.hex(0xFF9EB5, 0.44 * blushAlpha).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: -7.6, y: -4.2, width: 15.2, height: 8.4))
                RGBA.hex(0xFF7597, 0.42 * blushAlpha).setStroke(in: ctx)
                ctx.setLineWidth(1.05)
                ctx.setLineCap(.round)
                for dx: CGFloat in [-2.2, 1.8] {
                    ctx.move(to: CGPoint(x: dx - 1.1, y: 1.8))
                    ctx.addLine(to: CGPoint(x: dx + 1.1, y: -1.8))
                }
                ctx.strokePath()
                ctx.restoreGState()
            }
        }

        // 1. 3D-Projected Eyes with authentic spherical foreshortening & parallax!
        drawEye3D(in: ctx, isLeft: true, yawRad: yawRad, pitchRad: pitchRad, physics: physics, eyeTheme: eyeTheme, coat: coat)
        drawEye3D(in: ctx, isLeft: false, yawRad: yawRad, pitchRad: pitchRad, physics: physics, eyeTheme: eyeTheme, coat: coat)

        // 1b. Cute little kitty nose + delicate `:3` mouth hint on Siamese (小豆泥 charm!)
        if coat == .siamese {
            let nose = projectHead3D(x: 0, y: 8.2, z: 29.0, yawRad: yawRad, pitchRad: pitchRad).pt
            let mouthL = projectHead3D(x: -4.2, y: 12.2, z: 28.4, yawRad: yawRad, pitchRad: pitchRad).pt
            let mouthM = projectHead3D(x: 0, y: 11.2, z: 28.8, yawRad: yawRad, pitchRad: pitchRad).pt
            let mouthR = projectHead3D(x: 4.2, y: 12.2, z: 28.4, yawRad: yawRad, pitchRad: pitchRad).pt
            ctx.saveGState()
            // Tiny warm dark-rose-espresso triangle nose
            let nPath = CGMutablePath()
            nPath.move(to: CGPoint(x: nose.x - 2.3, y: nose.y - 1.1))
            nPath.addQuadCurve(to: CGPoint(x: nose.x + 2.3, y: nose.y - 1.1), control: CGPoint(x: nose.x, y: nose.y - 1.6))
            nPath.addQuadCurve(to: CGPoint(x: nose.x, y: nose.y + 1.5), control: CGPoint(x: nose.x + 1.8, y: nose.y + 0.6))
            nPath.addQuadCurve(to: CGPoint(x: nose.x - 2.3, y: nose.y - 1.1), control: CGPoint(x: nose.x - 1.8, y: nose.y + 0.6))
            nPath.closeSubpath()
            ctx.setFillColor(red: 0.14, green: 0.09, blue: 0.08, alpha: 0.95)
            ctx.addPath(nPath)
            ctx.fillPath()
            // Delicate light-mocha `ω` kitty mouth (hidden while mouth is open yawning or munching)
            if physics.yawnAmount < 0.15 && !munchMouthActive {
                ctx.setStrokeColor(red: 0.78, green: 0.66, blue: 0.56, alpha: 0.55)
                ctx.setLineWidth(1.05)
                ctx.setLineCap(.round)
                ctx.move(to: mouthL)
                ctx.addQuadCurve(to: mouthM, control: CGPoint(x: (mouthL.x + mouthM.x) * 0.5, y: mouthL.y + 1.6))
                ctx.addQuadCurve(to: mouthR, control: CGPoint(x: (mouthM.x + mouthR.x) * 0.5, y: mouthR.y + 1.6))
                ctx.strokePath()
            }
            ctx.restoreGState()
        }

        if patterned(coat) {
            drawPatternedMuzzle(
                in: ctx,
                yawRad: yawRad,
                pitchRad: pitchRad,
                coat: coat,
                yawn: physics.yawnAmount,
                suppressClosedMouth: munchMouthActive
            )
        }
        if munchMouthActive {
            drawSnackMunchMouth(in: ctx, yawRad: yawRad, pitchRad: pitchRad, physics: physics, coat: coat)
        }
        if physics.yawnAmount > 0.03 {
            drawYawnMouth(in: ctx, yawRad: yawRad, pitchRad: pitchRad, yawn: physics.yawnAmount, coat: coat)
            if CatSettings.shared.effectiveChristmasActive && CatSettings.shared.christmasInteractions && physics.yawnAmount > 0.18 {
                let baseMouthY: CGFloat = (coat == .exoticMimi) ? 12.2 : (coat == .chinchillaYige ? 13.8 : 15.8)
                let mouthOrigin = projectHead3D(
                    x: 0,
                    y: baseMouthY + max(0, min(1, physics.yawnAmount)) * 2.4,
                    z: 30.2,
                    yawRad: yawRad,
                    pitchRad: pitchRad
                ).pt
                ChristmasStageRenderer.drawYawnWinterBreath(
                    in: ctx,
                    mouthOrigin: mouthOrigin,
                    yawn: physics.yawnAmount,
                    time: physics.time
                )
            }
        }

        // 2. 3D-Projected Whiskers (outer-side whiskers poke out past silhouette when turning!)
        drawWhiskers3D(in: ctx, yawRad: yawRad, pitchRad: pitchRad, physics: physics, coat: coat)

        // 2b. Christmas Mode perched nose snowflake + melting ice droplets (.noseSnowflake)
        if CatSettings.shared.effectiveChristmasActive && physics.isSoloPlaying && physics.soloPlayKind == .noseSnowflake {
            let noseLocalY: CGFloat
            let noseLocalZ: CGFloat
            if coat == .exoticMimi {
                noseLocalY = 4.0
                noseLocalZ = 30.0
            } else if coat == .chinchillaYige {
                noseLocalY = 6.2
                noseLocalZ = 30.0
            } else if coat == .siamese {
                noseLocalY = 8.2
                noseLocalZ = 29.2
            } else if patterned(coat) {
                noseLocalY = 9.8
                noseLocalZ = 29.8
            } else {
                noseLocalY = 9.2
                noseLocalZ = 29.5
            }
            let noseTip = projectHead3D(x: 0, y: noseLocalY, z: noseLocalZ, yawRad: yawRad, pitchRad: pitchRad).pt
            ChristmasStageRenderer.drawNoseSnowflake(in: ctx, nosePoint: noseTip, progress: physics.soloPlayProgress)
        }

        // 3. Expressive emotion badges: Anger vein (💢) & Dizzy orbiting stars (✦) & Scruff pinch!
        let anger = max(0, min(1, physics.angerIntensity.value))
        if anger > 0.25 {
            let aAlpha = min(1.0, (anger - 0.25) / 0.35)
            let pulse = 1.0 + sin(physics.time * 14.0) * 0.10
            let pt = projectHead3D(x: 28.0, y: -22.0, z: 24.0, yawRad: yawRad, pitchRad: pitchRad).pt
            ctx.saveGState()
            ctx.translateBy(x: pt.x, y: pt.y)
            ctx.scaleBy(x: pulse, y: pulse)
            ctx.setStrokeColor(red: 0.96, green: 0.22, blue: 0.28, alpha: 0.95 * aAlpha)
            ctx.setLineWidth(2.0)
            ctx.setLineCap(.round)
            // Classic 4-corner anime anger vein mark
            let d: CGFloat = 2.4, r: CGFloat = 6.2
            for (sx, sy): (CGFloat, CGFloat) in [(-1,-1), (1,-1), (-1,1), (1,1)] {
                ctx.move(to: CGPoint(x: sx * r, y: sy * d))
                ctx.addQuadCurve(to: CGPoint(x: sx * d, y: sy * r), control: CGPoint(x: sx * d, y: sy * d))
            }
            ctx.strokePath()
            ctx.restoreGState()
        }

        ctx.restoreGState()
    }

    private static func drawYawnMouth(in ctx: CGContext, yawRad: CGFloat, pitchRad: CGFloat, yawn: CGFloat, coat: CatCoatTheme) {
        let y = max(0, min(1, yawn))
        let baseMouthY: CGFloat = (coat == .exoticMimi) ? 12.2 : (coat == .chinchillaYige ? 13.8 : 15.8)
        let center = projectHead3D(x: 0, y: baseMouthY + y * 2.4, z: 30.2, yawRad: yawRad, pitchRad: pitchRad).pt
        // Inverted-triangle (▼) cat yawn: wide gently arched upper lip tapering to a narrower rounded lower jaw!
        let rx = 4.0 + y * 6.8
        let ry = 1.6 + y * 7.6

        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)

        let mouth = CGMutablePath()
        mouth.move(to: CGPoint(x: 0, y: -ry * 0.84))
        mouth.addCurve(
            to: CGPoint(x: rx, y: -ry * 0.44),
            control1: CGPoint(x: rx * 0.56, y: -ry * 0.94),
            control2: CGPoint(x: rx * 1.02, y: -ry * 0.76)
        )
        mouth.addCurve(
            to: CGPoint(x: 0, y: ry * 1.02),
            control1: CGPoint(x: rx * 0.94, y: ry * 0.24),
            control2: CGPoint(x: rx * 0.42, y: ry * 1.02)
        )
        mouth.addCurve(
            to: CGPoint(x: -rx, y: -ry * 0.44),
            control1: CGPoint(x: -rx * 0.42, y: ry * 1.02),
            control2: CGPoint(x: -rx * 0.94, y: ry * 0.24)
        )
        mouth.addCurve(
            to: CGPoint(x: 0, y: -ry * 0.84),
            control1: CGPoint(x: -rx * 1.02, y: -ry * 0.76),
            control2: CGPoint(x: -rx * 0.56, y: -ry * 0.94)
        )
        mouth.closeSubpath()

        ctx.setFillColor(red: 0.78, green: 0.19, blue: 0.25, alpha: 0.98)
        ctx.addPath(mouth)
        ctx.fillPath()

        ctx.saveGState()
        ctx.addPath(mouth)
        ctx.clip()

        ctx.setFillColor(red: 0.55, green: 0.10, blue: 0.16, alpha: 0.55)
        ctx.fillEllipse(in: CGRect(x: -rx * 0.62, y: -ry * 0.68, width: rx * 1.24, height: ry * 0.90))

        if y > 0.22 {
            let tAlpha = min(1.0, (y - 0.22) / 0.35)
            ctx.setFillColor(red: 0.95, green: 0.48, blue: 0.55, alpha: 0.92 * tAlpha)
            let tongue = CGMutablePath()
            tongue.move(to: CGPoint(x: -rx * 0.52, y: ry * 0.52))
            tongue.addQuadCurve(to: CGPoint(x: 0, y: ry * 0.30), control: CGPoint(x: -rx * 0.26, y: ry * 0.14))
            tongue.addQuadCurve(to: CGPoint(x: rx * 0.52, y: ry * 0.52), control: CGPoint(x: rx * 0.26, y: ry * 0.14))
            tongue.addQuadCurve(to: CGPoint(x: -rx * 0.52, y: ry * 0.52), control: CGPoint(x: 0, y: ry * 1.22))
            tongue.closeSubpath()
            ctx.addPath(tongue)
            ctx.fillPath()
        }

        if y > 0.28 {
            let fScale = min(1.0, (y - 0.28) / 0.32)
            ctx.setFillColor(red: 1.0, green: 0.99, blue: 0.96, alpha: 0.98)
            let upperBaseY = -ry * 0.76
            let upperLen = (2.6 + y * 2.2) * fScale
            let upperHalfW = (1.15 + y * 0.55) * fScale
            for sign: CGFloat in [-1, 1] {
                let fx = sign * rx * 0.48
                let fang = CGMutablePath()
                fang.move(to: CGPoint(x: fx - upperHalfW, y: upperBaseY - 0.8))
                fang.addLine(to: CGPoint(x: fx + upperHalfW, y: upperBaseY - 0.8))
                fang.addQuadCurve(to: CGPoint(x: fx - sign * 0.25, y: upperBaseY + upperLen), control: CGPoint(x: fx + upperHalfW * 0.45, y: upperBaseY + upperLen * 0.62))
                fang.addQuadCurve(to: CGPoint(x: fx - upperHalfW, y: upperBaseY - 0.8), control: CGPoint(x: fx - upperHalfW * 0.45, y: upperBaseY + upperLen * 0.62))
                fang.closeSubpath()
                ctx.addPath(fang)
                ctx.fillPath()
            }
            let lowerBaseY = ry * 0.82
            let lowerLen = (1.5 + y * 1.2) * fScale
            let lowerHalfW = (0.78 + y * 0.30) * fScale
            for sign: CGFloat in [-1, 1] {
                let fx = sign * rx * 0.26
                let fang = CGMutablePath()
                fang.move(to: CGPoint(x: fx - lowerHalfW, y: lowerBaseY + 0.8))
                fang.addLine(to: CGPoint(x: fx + lowerHalfW, y: lowerBaseY + 0.8))
                fang.addQuadCurve(to: CGPoint(x: fx - sign * 0.15, y: lowerBaseY - lowerLen), control: CGPoint(x: fx + lowerHalfW * 0.4, y: lowerBaseY - lowerLen * 0.55))
                fang.addQuadCurve(to: CGPoint(x: fx - lowerHalfW, y: lowerBaseY + 0.8), control: CGPoint(x: fx - lowerHalfW * 0.4, y: lowerBaseY - lowerLen * 0.55))
                fang.closeSubpath()
                ctx.addPath(fang)
                ctx.fillPath()
            }
        }
        ctx.restoreGState()

        if coat == .classicBlack || coat == .siamese {
            ctx.setStrokeColor(red: 0.42, green: 0.08, blue: 0.12, alpha: 0.85)
        } else {
            ctx.setStrokeColor(red: 0.56, green: 0.22, blue: 0.26, alpha: 0.72)
        }
        ctx.setLineWidth(1.0)
        ctx.addPath(mouth)
        ctx.strokePath()

        ctx.restoreGState()
    }

    private static let patternedMuzzleLocal: [CGPoint] = [
        CGPoint(x: -2.9, y: 8.5), CGPoint(x: -1.8, y: 8.1), CGPoint(x: 1.8, y: 8.1), CGPoint(x: 2.9, y: 8.5),
        CGPoint(x: 3.2, y: 8.9), CGPoint(x: 0.8, y: 12.1), CGPoint(x: 0, y: 12.3), CGPoint(x: -0.8, y: 12.1),
        CGPoint(x: -3.2, y: 8.9), CGPoint(x: -2.9, y: 8.5), CGPoint(x: -5.9, y: 14.4), CGPoint(x: -4.7, y: 18),
        CGPoint(x: -1.4, y: 18), CGPoint(x: 0, y: 14.3), CGPoint(x: 1.4, y: 18), CGPoint(x: 4.7, y: 18),
        CGPoint(x: 5.9, y: 14.4), CGPoint(x: 0, y: 12.0)
    ]

    // Small opaque nose and soft mouth on the existing white muzzle, below whiskers.
    // All control points share the head's yaw/pitch projection; the caller applies roll.
    private static func drawPatternedMuzzle(
        in ctx: CGContext,
        yawRad: CGFloat,
        pitchRad: CGFloat,
        coat: CatCoatTheme,
        yawn: CGFloat,
        suppressClosedMouth: Bool = false
    ) {
        if coat == .chinchillaYige {
            ctx.saveGState()
            func P(_ lx: CGFloat, _ ly: CGFloat, _ lz: CGFloat = 29.4) -> CGPoint {
                projectHead3D(x: lx, y: ly, z: lz, yawRad: yawRad, pitchRad: pitchRad).pt
            }

            // 1. Soft #E2E6EB Persian peanut muzzle pads framing the high-set coral-brick nose!
            for sign: CGFloat in [-1, 1] {
                let pad = CGMutablePath()
                pad.move(to: P(sign * 0.8, 6.8, 29.5))
                pad.addCurve(
                    to: P(sign * 14.2, 11.8, 28.1),
                    control1: P(sign * 7.2, 6.0, 29.1),
                    control2: P(sign * 14.0, 8.2, 28.4)
                )
                pad.addCurve(
                    to: P(sign * 7.2, 15.6, 28.6),
                    control1: P(sign * 14.4, 14.6, 28.0),
                    control2: P(sign * 11.0, 15.8, 28.4)
                )
                pad.addCurve(
                    to: P(sign * 0.4, 10.2, 29.6),
                    control1: P(sign * 4.2, 14.8, 29.0),
                    control2: P(sign * 1.6, 12.2, 29.4)
                )
                pad.closeSubpath()
                RGBA.hex(0xE2E6EB, 0.94).setFill(in: ctx)
                ctx.addPath(pad)
                ctx.fillPath()

                // Delicate cool silver whisker-pore dots
                RGBA.hex(0x7E8794, 0.44).setFill(in: ctx)
                for (dx, dy): (CGFloat, CGFloat) in [(5.6, 9.8), (9.6, 10.8), (7.6, 13.0)] {
                    let wp = P(sign * dx, dy, 29.0)
                    ctx.fillEllipse(in: CGRect(x: wp.x - 0.80, y: wp.y - 0.72, width: 1.6, height: 1.44))
                }
            }

            // 2. High-set coral-brick Persian nose (y = 4.6..7.8, #D47E7A) framed by bold #1D1F21 nose liner!
            let nLeft  = P(-3.7, 5.4, 29.8)
            let nTopL  = P(-2.0, 4.6, 30.0)
            let nTopR  = P( 2.0, 4.6, 30.0)
            let nRight = P( 3.7, 5.4, 29.8)
            let nBotR  = P( 1.4, 7.5, 29.9)
            let nBot   = P( 0.0, 7.8, 30.0)
            let nBotL  = P(-1.4, 7.5, 29.9)

            let yigeNose = CGMutablePath()
            yigeNose.move(to: nLeft)
            yigeNose.addCurve(to: nRight, control1: nTopL, control2: nTopR)
            yigeNose.addQuadCurve(to: nBot, control: nBotR)
            yigeNose.addQuadCurve(to: nLeft, control: nBotL)
            yigeNose.closeSubpath()

            RGBA.hex(0xD47E7A).setFill(in: ctx)
            ctx.addPath(yigeNose)
            ctx.fillPath()

            let sheen = P(0, 5.3, 30.1)
            RGBA.hex(0xEAA4A0, 0.45).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: sheen.x - 2.0, y: sheen.y - 0.65, width: 4.0, height: 1.3))

            RGBA.hex(0x1D1F21, 0.94).setStroke(in: ctx)
            ctx.setLineWidth(1.22)
            ctx.addPath(yigeNose)
            ctx.strokePath()

            // Crisp dark nostril slits
            ctx.setLineWidth(1.28)
            ctx.setLineCap(.round)
            for sign: CGFloat in [-1, 1] {
                ctx.move(to: P(sign * 2.8, 6.0, 29.9))
                ctx.addLine(to: P(sign * 1.3, 6.9, 30.0))
            }
            ctx.strokePath()

            // 3. Downturned Persian `人` mouth
            if yawn < 0.15 && !suppressClosedMouth {
                let apex  = P(0.0, 10.6, 29.9)
                let lipL  = P(-7.2, 15.6, 28.9)
                let lipR  = P( 7.2, 15.6, 28.9)
                let ctrlL = P(-3.2, 11.8, 29.6)
                let ctrlR = P( 3.2, 11.8, 29.6)

                RGBA.hex(0x1D1F21, 0.88).setStroke(in: ctx)
                ctx.setLineWidth(1.38)
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                ctx.move(to: nBot)
                ctx.addLine(to: apex)
                ctx.move(to: lipL)
                ctx.addQuadCurve(to: apex, control: ctrlL)
                ctx.addQuadCurve(to: lipR, control: ctrlR)
                ctx.strokePath()
            }

            ctx.restoreGState()
            return
        }

        if coat == .exoticMimi {
            ctx.saveGState()
            func P(_ lx: CGFloat, _ ly: CGFloat, _ lz: CGFloat = 29.2) -> CGPoint {
                projectHead3D(x: lx, y: ly, z: lz, yawRad: yawRad, pitchRad: pitchRad).pt
            }

            // 1. Plump snow-white round chin puff (y: 12.5 ... 23.5, width ~24pt) below the mouth!
            let chinHalo = CGMutablePath()
            chinHalo.move(to: P(0, 11.8, 28.5))
            chinHalo.addCurve(to: P(13.4, 17.6, 27.6), control1: P(7.6, 11.8, 28.3), control2: P(13.6, 14.0, 27.9))
            chinHalo.addCurve(to: P(0, 24.2, 27.8), control1: P(13.2, 21.6, 27.5), control2: P(6.8, 24.2, 27.8))
            chinHalo.addCurve(to: P(-13.4, 17.6, 27.6), control1: P(-6.8, 24.2, 27.8), control2: P(-13.2, 21.6, 27.5))
            chinHalo.addCurve(to: P(0, 11.8, 28.5), control1: P(-13.6, 14.0, 27.9), control2: P(-7.6, 11.8, 28.3))
            chinHalo.closeSubpath()
            RGBA.hex(0xEBE3D5, 0.80).setFill(in: ctx)
            ctx.addPath(chinHalo)
            ctx.fillPath()

            let chinPuff = CGMutablePath()
            chinPuff.move(to: P(0, 12.5, 28.8))
            chinPuff.addCurve(to: P(12.0, 17.8, 28.0), control1: P(6.8, 12.5, 28.6), control2: P(12.2, 14.5, 28.2))
            chinPuff.addCurve(to: P(0, 23.5, 28.1), control1: P(11.8, 21.2, 27.9), control2: P(6.2, 23.5, 28.1))
            chinPuff.addCurve(to: P(-12.0, 17.8, 28.0), control1: P(-6.2, 23.5, 28.1), control2: P(-11.8, 21.2, 27.9))
            chinPuff.addCurve(to: P(0, 12.5, 28.8), control1: P(-12.2, 14.5, 28.2), control2: P(-6.8, 12.5, 28.6))
            chinPuff.closeSubpath()
            RGBA.hex(0xF9F7F2, 0.98).setFill(in: ctx)
            ctx.addPath(chinPuff)
            ctx.fillPath()

            // 2. Two puffy cream-white peanut whisker pads (#F2EDE3) flanking the philtrum!
            for sign: CGFloat in [-1, 1] {
                let pad = CGMutablePath()
                pad.move(to: P(sign * 0.8, 5.2, 29.4))
                pad.addCurve(
                    to: P(sign * 15.2, 10.6, 28.0),
                    control1: P(sign * 7.8, 4.4, 29.0),
                    control2: P(sign * 15.0, 6.8, 28.3)
                )
                pad.addCurve(
                    to: P(sign * 7.8, 14.4, 28.5),
                    control1: P(sign * 15.4, 13.4, 27.9),
                    control2: P(sign * 11.6, 14.8, 28.3)
                )
                pad.addCurve(
                    to: P(sign * 0.4, 8.8, 29.5),
                    control1: P(sign * 4.5, 13.8, 28.9),
                    control2: P(sign * 1.6, 11.0, 29.3)
                )
                pad.closeSubpath()
                RGBA.hex(0xF2EDE3, 0.96).setFill(in: ctx)
                ctx.addPath(pad)
                ctx.fillPath()

                // Soft warm taupe outer-cheek cushion shadow so the peanut pads pop in 3D
                let padShade = CGMutablePath()
                padShade.move(to: P(sign * 11.8, 5.8, 28.4))
                padShade.addQuadCurve(to: P(sign * 15.4, 11.4, 27.9), control: P(sign * 15.6, 8.2, 28.0))
                RGBA.hex(0x5A4A3C, 0.34).setStroke(in: ctx)
                ctx.setLineWidth(1.2)
                ctx.setLineCap(.round)
                ctx.addPath(padShade)
                ctx.strokePath()

                // 3 tiny dark whisker-pore dots on each peanut pad!
                RGBA.hex(0x28201A, 0.68).setFill(in: ctx)
                for (dx, dy): (CGFloat, CGFloat) in [(5.8, 8.2), (10.2, 9.4), (8.2, 11.7)] {
                    let wp = P(sign * dx, dy, 29.0)
                    ctx.fillEllipse(in: CGRect(x: wp.x - 0.90, y: wp.y - 0.80, width: 1.8, height: 1.6))
                }
            }

            // 3. Exotic nasal stop crease + High-set brick-cocoa flat nose tucked right between the eyes (y: 2.2 ... 5.8)!
            let stopL = P(-4.2, 1.0, 29.2)
            let stopM = P( 0.0, 1.4, 29.4)
            let stopR = P( 4.2, 1.0, 29.2)
            RGBA.hex(0x2A211B, 0.50).setStroke(in: ctx)
            ctx.setLineWidth(1.30)
            ctx.setLineCap(.round)
            ctx.move(to: stopL)
            ctx.addQuadCurve(to: stopR, control: stopM)
            ctx.strokePath()

            let nLeft  = P(-4.2, 3.1, 29.7)
            let nTopL  = P(-2.2, 2.2, 29.9)
            let nTopR  = P( 2.2, 2.2, 29.9)
            let nRight = P( 4.2, 3.1, 29.7)
            let nBotR  = P( 1.6, 5.4, 29.8)
            let nBot   = P( 0.0, 5.8, 29.9)
            let nBotL  = P(-1.6, 5.4, 29.8)

            let exNose = CGMutablePath()
            exNose.move(to: nLeft)
            exNose.addCurve(to: nRight, control1: nTopL, control2: nTopR)
            exNose.addQuadCurve(to: nBot, control: nBotR)
            exNose.addQuadCurve(to: nLeft, control: nBotL)
            exNose.closeSubpath()

            RGBA.hex(0x7A493A).setFill(in: ctx)
            ctx.addPath(exNose)
            ctx.fillPath()

            // Subtle warm highlight across flat upper nose leather
            let sheen = P(0, 3.0, 30.0)
            RGBA.hex(0x965F4E, 0.55).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: sheen.x - 2.3, y: sheen.y - 0.7, width: 4.6, height: 1.4))

            RGBA.hex(0x1E1815, 0.90).setStroke(in: ctx)
            ctx.setLineWidth(1.05)
            ctx.addPath(exNose)
            ctx.strokePath()

            // Distinct dark nostril slits on left & right wings
            ctx.setLineWidth(1.40)
            for sign: CGFloat in [-1, 1] {
                ctx.move(to: P(sign * 3.1, 3.9, 29.8))
                ctx.addLine(to: P(sign * 1.4, 4.9, 29.9))
            }
            ctx.strokePath()

            // 4. Iconic downturned inverted-V `人` / `︵` grumpy-sweet mouth + subtle dark chin shadow crease!
            if yawn < 0.15 && !suppressClosedMouth {
                let philTop = nBot
                let apex    = P(0.0, 8.7, 29.8)
                let lipL    = P(-7.8, 14.5, 28.8)
                let lipR    = P( 7.8, 14.5, 28.8)
                let ctrlL   = P(-3.5, 10.2, 29.5)
                let ctrlR   = P( 3.5, 10.2, 29.5)

                // Subtle dark lower-lip tuft shadow right under the `人` apex (Photos 1 & 4!)
                let chinTuft = CGMutablePath()
                chinTuft.move(to: P(-4.4, 14.8, 28.8))
                chinTuft.addQuadCurve(to: P(4.4, 14.8, 28.8), control: P(0.0, 12.2, 29.2))
                chinTuft.addQuadCurve(to: P(-4.4, 14.8, 28.8), control: P(0.0, 16.4, 28.7))
                chinTuft.closeSubpath()
                RGBA.hex(0x52463C, 0.38).setFill(in: ctx)
                ctx.addPath(chinTuft)
                ctx.fillPath()

                // Tiny dark parted center lip apex triangle
                let parted = CGMutablePath()
                parted.move(to: apex)
                parted.addLine(to: P(2.3, 10.7, 29.5))
                parted.addQuadCurve(to: P(-2.3, 10.7, 29.5), control: P(0.0, 11.2, 29.5))
                parted.closeSubpath()
                RGBA.hex(0x231B16, 0.84).setFill(in: ctx)
                ctx.addPath(parted)
                ctx.fillPath()

                // Crisp downturned `人` lip arch (#2A221D, width 1.45)
                RGBA.hex(0x2A221D, 0.92).setStroke(in: ctx)
                ctx.setLineWidth(1.45)
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                ctx.move(to: philTop)
                ctx.addLine(to: apex)
                ctx.move(to: lipL)
                ctx.addQuadCurve(to: apex, control: ctrlL)
                ctx.addQuadCurve(to: lipR, control: ctrlR)
                ctx.strokePath()
            }

            ctx.restoreGState()
            return
        }

        let cy = cos(yawRad), sy = sin(yawRad)
        let cp = cos(pitchRad), sp = sin(pitchRad)
        withUnsafeTemporaryAllocation(of: CGPoint.self, capacity: 18) { p in
            for i in 0..<18 {
                let lp = patternedMuzzleLocal[i]
                let x1 = lp.x * cy + 30.0 * sy
                let z1 = -lp.x * sy + 30.0 * cy
                let y2 = lp.y * cp + z1 * sp
                p[i] = CGPoint(x: x1, y: y2)
            }
            ctx.saveGState()
            let nose = CGMutablePath()
            nose.move(to: p[0])
            nose.addCurve(to: p[3], control1: p[1], control2: p[2])
            nose.addCurve(to: p[6], control1: p[4], control2: p[5])
            nose.addCurve(to: p[9], control1: p[7], control2: p[8])
            nose.closeSubpath()
            if coat == .silverWuhua {
                // Wuhua's sweet coral-peach pink nose + distinct dark charcoal nostril wings (photo 1, 2, 4, 5!)
                RGBA.hex(0xE48B86).setFill(in: ctx)
                ctx.addPath(nose); ctx.fillPath()
                RGBA.hex(0x2B2827, 0.86).setStroke(in: ctx)
                ctx.setLineWidth(0.95); ctx.addPath(nose); ctx.strokePath()
                // Prominent dark nostril wing curves on left & right lower edges
                ctx.setLineWidth(1.35); ctx.setLineCap(.round)
                let nWingL = projectHead3D(x: -3.6, y: 9.8, z: 29.8, yawRad: yawRad, pitchRad: pitchRad).pt
                let nWingR = projectHead3D(x:  3.6, y: 9.8, z: 29.8, yawRad: yawRad, pitchRad: pitchRad).pt
                ctx.move(to: nWingL); ctx.addLine(to: p[8])
                ctx.move(to: nWingR); ctx.addLine(to: p[4])
                ctx.strokePath()
                // Subtle whisker-pad follicle dots on plump white peanut cheeks (photo 1, 3, 4, 5!)
                RGBA.hex(0x8E8B87, 0.36).setFill(in: ctx)
                for sign: CGFloat in [-1, 1] {
                    for (dx, dy): (CGFloat, CGFloat) in [(8.5, 11.8), (12.2, 12.6), (10.2, 14.8)] {
                        let wp = projectHead3D(x: sign * dx, y: dy, z: 28.6, yawRad: yawRad, pitchRad: pitchRad).pt
                        ctx.fillEllipse(in: CGRect(x: wp.x - 0.85, y: wp.y - 0.75, width: 1.7, height: 1.5))
                    }
                }
            } else if coat == .silverShaded {
                // Classic British Silver Shaded terracotta-rose nose with crisp dark charcoal nose liner!
                RGBA.hex(0xCE7272).setFill(in: ctx)
                ctx.addPath(nose); ctx.fillPath()
                RGBA.hex(0x36393E, 0.85).setStroke(in: ctx)
                ctx.setLineWidth(0.95); ctx.addPath(nose); ctx.strokePath()
            } else if coat == .tabbyNaonao {
                // Naonao signature ~38% larger plump bubblegum-pink nose (x: ±5.2, y: 7.2...12.4) + rosy nose-pad flush (Photo 2!)
                func NP(_ lx: CGFloat, _ ly: CGFloat, _ lz: CGFloat = 30.0) -> CGPoint {
                    projectHead3D(x: lx, y: ly, z: lz, yawRad: yawRad, pitchRad: pitchRad).pt
                }
                let flushPt = NP(0, 10.2, 29.7)
                drawRadialGlow(in: ctx, center: flushPt, radius: 9.8, color: RGBA.hex(0xF7B2BE, 0.30))
                RGBA.hex(0xF7B2BE, 0.38).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: flushPt.x - 8.2, y: flushPt.y - 5.2, width: 16.4, height: 10.4))

                let nL    = NP(-4.8, 8.0)
                let nTopL = NP(-2.8, 7.2)
                let nTopR = NP( 2.8, 7.2)
                let nR    = NP( 4.8, 8.0)
                let nOutR = NP( 5.4, 8.8)
                let nLowR = NP( 2.1, 12.0)
                let nTip  = NP( 0.0, 12.4)
                let nLowL = NP(-2.1, 12.0)
                let nOutL = NP(-5.4, 8.8)

                let bigNose = CGMutablePath()
                bigNose.move(to: nL)
                bigNose.addCurve(to: nR, control1: nTopL, control2: nTopR)
                bigNose.addCurve(to: nTip, control1: nOutR, control2: nLowR)
                bigNose.addCurve(to: nL, control1: nLowL, control2: nOutL)
                bigNose.closeSubpath()

                RGBA.hex(0xF598A6).setFill(in: ctx)
                ctx.addPath(bigNose); ctx.fillPath()

                // Soft dewy highlight across Naonao's plump pink nose top
                let nSheen = NP(0, 8.2, 30.1)
                RGBA.hex(0xFFD0D9, 0.50).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: nSheen.x - 2.6, y: nSheen.y - 0.85, width: 5.2, height: 1.7))

                RGBA.hex(0xC46E7B, 0.88).setStroke(in: ctx)
                ctx.setLineWidth(1.00); ctx.addPath(bigNose); ctx.strokePath()

                // Delicate rose nostril wing accents
                ctx.setLineWidth(1.15); ctx.setLineCap(.round)
                for sgn: CGFloat in [-1, 1] {
                    ctx.move(to: NP(sgn * 3.8, 9.6, 30.0))
                    ctx.addLine(to: NP(sgn * 2.1, 10.9, 30.0))
                }
                ctx.strokePath()

                RGBA.hex(0x9E978F, 0.32).setFill(in: ctx)
                for sign: CGFloat in [-1, 1] {
                    for (dx, dy): (CGFloat, CGFloat) in [(7.6, 12.4), (10.6, 13.1), (9.0, 15.0)] {
                        let wp = projectHead3D(x: sign * dx, y: dy, z: 28.6, yawRad: yawRad, pitchRad: pitchRad).pt
                        ctx.fillEllipse(in: CGRect(x: wp.x - 0.76, y: wp.y - 0.68, width: 1.52, height: 1.36))
                    }
                }
            } else if coat == .tabbyMittens {
                // Dragon Li warm brick-terracotta nose with dark tabby nose rim!
                RGBA.hex(0x885245).setFill(in: ctx)
                ctx.addPath(nose); ctx.fillPath()
                RGBA.hex(0x201E1C, 0.88).setStroke(in: ctx)
                ctx.setLineWidth(0.95); ctx.addPath(nose); ctx.strokePath()
            } else if coat == .munchkinDobby {
                // Dobby's terracotta-pink nose (#D98A82) framed with crisp #221F1E rim!
                RGBA.hex(0xD98A82).setFill(in: ctx)
                ctx.addPath(nose); ctx.fillPath()
                RGBA.hex(0x221F1E, 0.90).setStroke(in: ctx)
                ctx.setLineWidth(0.98); ctx.addPath(nose); ctx.strokePath()
                ctx.setLineWidth(1.20); ctx.setLineCap(.round)
                let nWingL = projectHead3D(x: -3.4, y: 9.7, z: 29.8, yawRad: yawRad, pitchRad: pitchRad).pt
                let nWingR = projectHead3D(x:  3.4, y: 9.7, z: 29.8, yawRad: yawRad, pitchRad: pitchRad).pt
                ctx.move(to: nWingL); ctx.addLine(to: p[8])
                ctx.move(to: nWingR); ctx.addLine(to: p[4])
                ctx.strokePath()
            } else if coat == .goldenDatou {
                // Datou's sakura-pink nose + signature tiny dark beauty mole on upper-left edge (x = -1.6, y = 7.6, #4A3931, r ~ 1.05pt)!
                RGBA.hex(0xE9939B).setFill(in: ctx)
                ctx.addPath(nose); ctx.fillPath()
                RGBA.hex(0x6B553E, 0.78).setStroke(in: ctx)
                ctx.setLineWidth(0.92); ctx.addPath(nose); ctx.strokePath()
                let molePt = projectHead3D(x: -1.6, y: 7.6, z: 30.15, yawRad: yawRad, pitchRad: pitchRad).pt
                RGBA.hex(0x4A3931, 0.94).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: molePt.x - 1.05, y: molePt.y - 1.05, width: 2.10, height: 2.10))
            } else if coat == .ragdollTagore {
                // Tagore's jet-black wet nose (#161515) with crisp #3E3D3F glossy sheen!
                RGBA.hex(0x161515).setFill(in: ctx)
                ctx.addPath(nose); ctx.fillPath()
                let sheenPt = projectHead3D(x: -0.4, y: 8.9, z: 30.15, yawRad: yawRad, pitchRad: pitchRad).pt
                RGBA.hex(0x3E3D3F, 0.88).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: sheenPt.x - 1.9, y: sheenPt.y - 0.65, width: 3.8, height: 1.3))
                RGBA.hex(0x0D0C0C, 0.92).setStroke(in: ctx)
                ctx.setLineWidth(0.85); ctx.addPath(nose); ctx.strokePath()
            } else {
                RGBA.hex(0xD98F9B).setFill(in: ctx)
                ctx.addPath(nose); ctx.fillPath()
            }
            if yawn < 0.15 && !suppressClosedMouth {
                if coat == .silverWuhua {
                    // Wuhua's sweet plump peanut-cheek 'ω' curves + tiny dark parted center lip cleft (photos 1, 2, 3, 5 — sweet & curious, never frowning!)
                    let lipCenter = projectHead3D(x: 0, y: 14.8, z: 29.9, yawRad: yawRad, pitchRad: pitchRad).pt
                    let cleftL = projectHead3D(x: -2.4, y: 16.8, z: 29.5, yawRad: yawRad, pitchRad: pitchRad).pt
                    let cleftR = projectHead3D(x:  2.4, y: 16.8, z: 29.5, yawRad: yawRad, pitchRad: pitchRad).pt
                    let lowerPeek = projectHead3D(x: 0, y: 17.2, z: 29.4, yawRad: yawRad, pitchRad: pitchRad).pt

                    // Tiny parted dark-rose center mouth triangle under philtrum
                    let cleft = CGMutablePath()
                    cleft.move(to: lipCenter)
                    cleft.addLine(to: cleftR)
                    cleft.addQuadCurve(to: cleftL, control: lowerPeek)
                    cleft.closeSubpath()
                    RGBA.hex(0x4A3638, 0.78).setFill(in: ctx)
                    ctx.addPath(cleft); ctx.fillPath()

                    // Soft rounded peanut-pad 'ω' smile curves sweeping gently outward & up!
                    RGBA.hex(0x464240, 0.76).setStroke(in: ctx)
                    ctx.setLineWidth(1.20); ctx.setLineCap(.round); ctx.setLineJoin(.round)
                    ctx.move(to: p[17]); ctx.addLine(to: lipCenter)
                    ctx.move(to: p[10]); ctx.addCurve(to: lipCenter, control1: p[11], control2: p[12])
                    ctx.addCurve(to: p[16], control1: p[14], control2: p[15])
                    ctx.strokePath()
                } else {
                    let mouthCol: RGBA
                    switch coat {
                    case .tabbyMittens:  mouthCol = RGBA.hex(0x3D3732, 0.78)
                    case .tabbyNaonao:   mouthCol = RGBA.hex(0x594B47, 0.80)
                    case .munchkinDobby: mouthCol = RGBA.hex(0x3E3A36, 0.82)
                    case .goldenDatou:   mouthCol = RGBA.hex(0x5B4A3C, 0.80)
                    case .ragdollTagore: mouthCol = RGBA.hex(0x4E4037, 0.86)
                    case .silverShaded:  mouthCol = RGBA.hex(0x6D7278, 0.76)
                    default:             mouthCol = RGBA.hex(0x8B8C86, 0.78)
                    }
                    mouthCol.setStroke(in: ctx)
                    ctx.setLineWidth(1.15); ctx.setLineCap(.round); ctx.setLineJoin(.round)
                    ctx.move(to: p[17]); ctx.addLine(to: p[13])
                    ctx.move(to: p[10]); ctx.addCurve(to: p[13], control1: p[11], control2: p[12])
                    ctx.addCurve(to: p[16], control1: p[14], control2: p[15]); ctx.strokePath()
                }
            }
            ctx.restoreGState()
        }
    }

    private static func drawEar3D(
        in ctx: CGContext,
        isLeft: Bool,
        yawRad: CGFloat,
        pitchRad: CGFloat,
        fold: CGFloat,
        twitch: CGFloat,
        coat: CatCoatTheme,
        outlineOnly: Bool = false
    ) {
        let sign: CGFloat = isLeft ? -1.0 : 1.0
        let isSiamese = (coat == .siamese)
        let isExotic = (coat == .exoticMimi)
        let isChubby = (coat == .silverShaded)
        let isWuhua = (coat == .silverWuhua)
        let isNaonao = (coat == .tabbyNaonao)
        let isSlim = (coat == .tabbyMittens)
        let isYige = (coat == .chinchillaYige)
        let isDobby = (coat == .munchkinDobby)
        let isDatou = (coat == .goldenDatou)
        let isTagore = (coat == .ragdollTagore)

        let baseTilt: CGFloat
        let earLen: CGFloat
        let innerX: CGFloat
        let outerX: CGFloat
        let tipBaseX: CGFloat
        let tipSpread: CGFloat
        switch coat {
        case .chinchillaYige:
            baseTilt = 0.31; earLen = 22.0; innerX = 16.8; outerX = 43.2; tipBaseX = 32.0; tipSpread = 5.4
        case .munchkinDobby:
            baseTilt = 0.14; earLen = 29.0; innerX = 10.8; outerX = 36.8; tipBaseX = 25.0; tipSpread = 4.2
        case .goldenDatou:
            baseTilt = 0.21; earLen = 24.8; innerX = 14.2; outerX = 41.5; tipBaseX = 29.4; tipSpread = 5.0
        case .ragdollTagore:
            baseTilt = 0.14; earLen = 28.6; innerX = 11.8; outerX = 38.6; tipBaseX = 26.8; tipSpread = 4.6
        case .exoticMimi:
            baseTilt = 0.29; earLen = 21.4; innerX = 17.5; outerX = 44.0; tipBaseX = 32.8; tipSpread = 5.6
        case .silverShaded:
            baseTilt = 0.18; earLen = 26.2; innerX = 12.5; outerX = 39.5; tipBaseX = 28.0; tipSpread = 4.8
        case .silverWuhua:
            baseTilt = 0.10; earLen = 32.2; innerX = 10.2; outerX = 37.2; tipBaseX = 25.8; tipSpread = 4.1
        case .tabbyNaonao:
            baseTilt = 0.08; earLen = 30.2; innerX = 7.6; outerX = 31.8; tipBaseX = 21.8; tipSpread = 3.6
        case .tabbyMittens:
            baseTilt = 0.03; earLen = 34.8; innerX = 7.8; outerX = 33.0; tipBaseX = 22.5; tipSpread = 3.2
        case .siamese:
            baseTilt = 0.14; earLen = 29.5; innerX = 10.0; outerX = 35.5; tipBaseX = 25.0; tipSpread = 4.2
        default:
            baseTilt = 0.06; earLen = 32.0; innerX = 9.0; outerX = 35.0; tipBaseX = 24.5; tipSpread = 3.8
        }

        let foldAngle = sign * (baseTilt + fold * 0.34) + twitch
        let tipDx = sin(foldAngle) * earLen
        let tipDy = -cos(foldAngle) * earLen

        let innerBaseY: CGFloat = (isExotic || isYige) ? -13.6 : (isNaonao ? -14.6 : (isSiamese ? -16.5 : -16.0))
        let outerBaseY: CGFloat
        if isExotic || isYige {
            outerBaseY = -2.4
        } else if isChubby || isDatou {
            outerBaseY = -3.5
        } else if isWuhua || isTagore || isDobby {
            outerBaseY = -4.2
        } else if isNaonao {
            outerBaseY = -4.0
        } else if isSiamese {
            outerBaseY = -4.5
        } else {
            outerBaseY = -5.0
        }
        let tipBaseY: CGFloat = (isExotic || isYige) ? -16.2 : (isNaonao ? -18.2 : (isSiamese ? -18.5 : -20.0))
        let innerBase3D = projectHead3D(x: sign * innerX, y: innerBaseY, z: 0.0, yawRad: yawRad, pitchRad: pitchRad).pt
        let outerBase3D = projectHead3D(x: sign * outerX, y: outerBaseY, z: -2.0, yawRad: yawRad, pitchRad: pitchRad).pt
        let tip3D       = projectHead3D(x: sign * tipBaseX + tipDx, y: tipBaseY + tipDy, z: -3.0, yawRad: yawRad, pitchRad: pitchRad).pt

        // Soft plush rounded-tip feline ear (extra rounded for Exotic Mimi & Chinchilla Yige!)
        let tipLeft  = CGPoint(x: tip3D.x - sign * tipSpread, y: tip3D.y + ((isExotic || isYige) ? 3.2 : 2.8))
        let tipRight = CGPoint(x: tip3D.x + sign * tipSpread, y: tip3D.y + ((isExotic || isYige) ? 3.5 : 3.2))

        let ear = CGMutablePath()
        ear.move(to: innerBase3D)
        ear.addQuadCurve(
            to: tipLeft,
            control: CGPoint(x: (innerBase3D.x + tipLeft.x) * 0.5 - sign * 1.5, y: (innerBase3D.y + tipLeft.y) * 0.5 - 2.0)
        )
        ear.addQuadCurve(to: tipRight, control: CGPoint(x: tip3D.x, y: tip3D.y - 2.2))
        ear.addQuadCurve(
            to: outerBase3D,
            control: CGPoint(x: (outerBase3D.x + tipRight.x) * 0.5 + sign * 2.5, y: (outerBase3D.y + tipRight.y) * 0.5 - 2.0)
        )
        ear.closeSubpath()

        ctx.saveGState()
        if outlineOnly {
            blackOutlineRGBA.setStroke(in: ctx)
            ctx.setLineWidth(blackOutlineWidth * 2.0)
            ctx.setLineJoin(.round)
            ctx.setLineCap(.round)
            ctx.addPath(ear)
            ctx.strokePath()
            ctx.restoreGState()
            return
        }
        let earOuterFill: RGBA = isYige ? RGBA.hex(0xC8CFD7) : earTailRGBA(coat)
        earOuterFill.setFill(in: ctx)
        ctx.addPath(ear)
        ctx.fillPath()
        if isExotic {
            // Dark charcoal outer ear tips & plush rim on Exotic Mimi!
            ctx.saveGState()
            ctx.addPath(ear)
            ctx.clip()
            RGBA.hex(0x231C17, 0.72).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: tip3D.x - 10.5, y: tip3D.y - 5.5, width: 21.0, height: 12.5))
            ctx.restoreGState()
            RGBA.hex(0x231C17, 0.76).setStroke(in: ctx)
            ctx.setLineWidth(1.25)
            ctx.addPath(ear)
            ctx.strokePath()
        } else if isSlim || isNaonao || isDobby {
            // Crisp dark charcoal ear rim on Dragon Li & pewter Munchkin tabby ears
            (isDobby ? RGBA.hex(0x45423E, 0.78) : RGBA.hex(0x1E1C1A, 0.72)).setStroke(in: ctx)
            ctx.setLineWidth(1.25)
            ctx.addPath(ear)
            ctx.strokePath()
        } else if isDatou {
            // Soft dark golden-tipped ear tips & warm rim on British Golden Datou!
            ctx.saveGState()
            ctx.addPath(ear)
            ctx.clip()
            RGBA.hex(0x6B553E, 0.55).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: tip3D.x - 9.5, y: tip3D.y - 4.8, width: 19.0, height: 11.0))
            ctx.restoreGState()
            RGBA.hex(0x6B553E, 0.64).setStroke(in: ctx)
            ctx.setLineWidth(1.10)
            ctx.addPath(ear)
            ctx.strokePath()
        } else if isTagore {
            // Deep velvet dark-seal ear outline (#16110F) popping off oat-cream crown rim
            RGBA.hex(0x16110F, 0.82).setStroke(in: ctx)
            ctx.setLineWidth(1.15)
            ctx.addPath(ear)
            ctx.strokePath()
        } else if isChubby || isWuhua || isYige {
            (isYige ? RGBA.hex(0x9099A6, 0.56) : (isWuhua ? RGBA.hex(0x9BA1AB, 0.50) : RGBA.hex(0x838992, 0.48))).setStroke(in: ctx)
            ctx.setLineWidth(1.0)
            ctx.addPath(ear)
            ctx.strokePath()
        }

        // Inner ear hollow for Siamese & all custom home cats
        if isSiamese || isCustomHomeCat(coat) {
            let inI = CGPoint(x: innerBase3D.x + (tip3D.x - innerBase3D.x) * 0.24 + sign * 3.0,
                              y: innerBase3D.y + (tip3D.y - innerBase3D.y) * 0.16)
            let outI = CGPoint(x: outerBase3D.x + (tip3D.x - outerBase3D.x) * 0.20 - sign * 3.8,
                               y: outerBase3D.y + (tip3D.y - outerBase3D.y) * 0.18)
            let tipI = CGPoint(x: (innerBase3D.x + outerBase3D.x) * 0.16 + tip3D.x * 0.68,
                               y: (innerBase3D.y + outerBase3D.y) * 0.14 + tip3D.y * 0.72 + 2.5)
            let inner = CGMutablePath()
            inner.move(to: inI)
            inner.addQuadCurve(to: tipI, control: CGPoint(x: (inI.x + tipI.x) * 0.5 - sign * 0.8, y: (inI.y + tipI.y) * 0.5))
            inner.addQuadCurve(to: outI, control: CGPoint(x: (outI.x + tipI.x) * 0.5 + sign * 1.2, y: (outI.y + tipI.y) * 0.5))
            inner.closeSubpath()
            let innerCol: RGBA
            switch coat {
            case .siamese:        innerCol = siameseInnerEarRGBA
            case .exoticMimi:     innerCol = RGBA.hex(0xCBB59B, 0.78)
            case .tabbyNaonao:    innerCol = RGBA.hex(0xD8BCA3, 0.76)
            case .silverWuhua:    innerCol = RGBA.hex(0xECCED2, 0.86)
            case .silverShaded:   innerCol = RGBA(0.92, 0.84, 0.85, 0.78)
            case .chinchillaYige: innerCol = RGBA.hex(0xDFD4D8, 0.78)
            case .munchkinDobby:  innerCol = RGBA.hex(0xDEC7BC, 0.80)
            case .goldenDatou:    innerCol = RGBA.hex(0xEED4C6, 0.82)
            case .ragdollTagore:  innerCol = RGBA.hex(0x3A2A22, 0.90)
            default:              innerCol = RGBA(0.68, 0.58, 0.50, 0.62)
            }
            innerCol.setFill(in: ctx)
            ctx.addPath(inner)
            ctx.fillPath()
            if isYige {
                // Yige: >65% of inner ear filled with lush long #F9FAFC white Persian ear furnishings!
                ctx.saveGState()
                ctx.addPath(inner)
                ctx.clip()
                let fluff = CGMutablePath()
                let fMid = CGPoint(x: (inI.x + outI.x) * 0.52, y: (inI.y + outI.y) * 0.50)
                let fHigh = CGPoint(x: inI.x * 0.32 + tipI.x * 0.68, y: inI.y * 0.32 + tipI.y * 0.68)
                let fOuter = CGPoint(x: outI.x * 0.62 + tipI.x * 0.38, y: outI.y * 0.62 + tipI.y * 0.38)
                fluff.move(to: inI)
                fluff.addQuadCurve(to: fHigh, control: CGPoint(x: fMid.x - sign * 2.0, y: fMid.y - 4.0))
                fluff.addQuadCurve(to: fOuter, control: CGPoint(x: fMid.x + sign * 2.5, y: fMid.y - 2.5))
                fluff.addLine(to: outI)
                fluff.closeSubpath()
                RGBA.hex(0xF9FAFC, 0.96).setFill(in: ctx)
                ctx.addPath(fluff)
                ctx.fillPath()
                ctx.restoreGState()

                RGBA.hex(0xF9FAFC, 0.96).setStroke(in: ctx)
                ctx.setLineWidth(1.85)
                ctx.setLineCap(.round)
                for (u, v): (CGFloat, CGFloat) in [(0.15, 0.58), (0.34, 0.72), (0.54, 0.64), (0.72, 0.48)] {
                    let sPt = CGPoint(x: inI.x + (outI.x - inI.x) * u * 0.4, y: inI.y + (outI.y - inI.y) * u * 0.4)
                    let ePt = CGPoint(x: sPt.x + (outI.x - inI.x) * v * 0.72 + (tipI.x - sPt.x) * 0.35,
                                      y: sPt.y + (tipI.y - sPt.y) * v * 0.68)
                    ctx.move(to: sPt)
                    ctx.addLine(to: ePt)
                }
                ctx.strokePath()
            } else if isTagore {
                // Tagore: crisp long #F0EEE9 white Ragdoll ear tufts sweeping cleanly across dark seal inner ear!
                RGBA.hex(0xF0EEE9, 0.94).setStroke(in: ctx)
                ctx.setLineWidth(1.65)
                ctx.setLineCap(.round)
                ctx.move(to: CGPoint(x: inI.x + sign * 0.6, y: inI.y + 1.2))
                ctx.addLine(to: CGPoint(x: (inI.x + outI.x) * 0.54, y: (inI.y + outI.y) * 0.48 - 4.5))
                ctx.move(to: CGPoint(x: inI.x + sign * 1.4, y: inI.y + 3.4))
                ctx.addLine(to: CGPoint(x: (inI.x + outI.x) * 0.60, y: (inI.y + outI.y) * 0.52 - 1.5))
                ctx.move(to: CGPoint(x: inI.x + sign * 2.2, y: inI.y + 5.2))
                ctx.addLine(to: CGPoint(x: (inI.x + outI.x) * 0.56, y: (inI.y + outI.y) * 0.56 + 1.2))
                ctx.strokePath()
            } else if isWuhua || isExotic || isNaonao || isDobby || isDatou {
                let tuftCol: RGBA = isExotic
                    ? RGBA.hex(0xEFE6D8, 0.88)
                    : (isDatou ? RGBA.hex(0xFBF8F1, 0.88) : (isDobby ? RGBA.hex(0xF0EEE8, 0.84) : (isNaonao ? RGBA.hex(0xF6F2E8, 0.80) : RGBA.hex(0xFAF9F7, 0.88))))
                tuftCol.setStroke(in: ctx)
                ctx.setLineWidth(1.45)
                ctx.setLineCap(.round)
                ctx.move(to: CGPoint(x: inI.x + sign * 0.8, y: inI.y + 1.5))
                ctx.addLine(to: CGPoint(x: (inI.x + outI.x) * 0.52, y: (inI.y + outI.y) * 0.5 - 3.0))
                if isExotic || isDatou {
                    ctx.move(to: CGPoint(x: inI.x + sign * 2.2, y: inI.y + 3.2))
                    ctx.addLine(to: CGPoint(x: (inI.x + outI.x) * 0.58, y: (inI.y + outI.y) * 0.5 - 0.6))
                }
                ctx.strokePath()
            }
        }
        ctx.restoreGState()
    }

    private static func drawEye3D(
        in ctx: CGContext,
        isLeft: Bool,
        yawRad: CGFloat,
        pitchRad: CGFloat,
        physics: CatPhysics,
        eyeTheme: EyeColorTheme,
        coat: CatCoatTheme
    ) {
        let sign: CGFloat = isLeft ? -1.0 : 1.0
        let eyeRGBA = eyePrimaryRGBA(eyeTheme)

        // Eye sits on the front surface of the 3D head sphere
        let eyeX: CGFloat
        let eyeY: CGFloat
        switch coat {
        case .goldenDatou:    eyeX = 19.6; eyeY = -1.8
        case .exoticMimi:     eyeX = 19.2; eyeY = -1.8
        case .chinchillaYige: eyeX = 19.0; eyeY = -2.2
        case .silverWuhua:    eyeX = 18.8; eyeY = -2.2
        case .ragdollTagore:  eyeX = 18.2; eyeY = -2.0
        case .munchkinDobby:  eyeX = 17.6; eyeY = -2.0
        case .tabbyNaonao:    eyeX = 15.6; eyeY = -2.0
        default:              eyeX = 17.2; eyeY = -2.0
        }
        let proj = projectHead3D(x: sign * eyeX, y: eyeY, z: 27.5, yawRad: yawRad, pitchRad: pitchRad)

        // Authentic spherical foreshortening: the eye turning away toward the edge narrows horizontally!
        let eyeNormalAngle = yawRad + sign * 0.34
        let foreshortenX = max(0.64, min(1.06, cos(eyeNormalAngle) / cos(0.34)))
        let foreshortenY = max(0.78, min(1.03, cos(pitchRad * 0.85)))

        ctx.saveGState()
        ctx.translateBy(x: proj.pt.x, y: proj.pt.y)
        ctx.scaleBy(x: foreshortenX, y: foreshortenY)

        // Mode 0: Dizzy spinning spiral eyes (@ @) — appear AFTER initial golden stars warning (>0.28) or shake-dizzy (>0.12)!
        let dizzy = max(0, min(1, physics.dizzyIntensity.value))
        let scruffDizzy = max(0, min(1, physics.scruffDizzyIntensity.value))
        if dizzy > 0.28 || scruffDizzy > 0.12 {
            let dizzyRx: CGFloat = (coat == .exoticMimi) ? 8.6 : 11.5
            let dizzyRy: CGFloat = (coat == .exoticMimi) ? 8.2 : 11.0
            let spiralBase: CGFloat = (coat == .exoticMimi) ? 0.8 : 1.0
            let spiralMax: CGFloat = (coat == .exoticMimi) ? 6.3 : 8.6
            ctx.setFillColor(red: 0.98, green: 0.98, blue: 0.96, alpha: 0.95)
            ctx.fillEllipse(in: CGRect(x: -dizzyRx, y: -dizzyRy, width: dizzyRx * 2.0, height: dizzyRy * 2.0))
            ctx.setStrokeColor(red: 0.14, green: 0.14, blue: 0.18, alpha: 0.95)
            ctx.setLineWidth((coat == .exoticMimi) ? 1.55 : 1.85)
            ctx.setLineCap(.round)
            let spiral = CGMutablePath()
            let spin = physics.dizzyPhase * (isLeft ? 1.0 : -1.0)
            for step in 0...42 {
                let t = CGFloat(step) / 42.0
                let theta = spin + t * .pi * 5.2
                let rad = spiralBase + t * spiralMax
                let px = cos(theta) * rad
                let py = sin(theta) * rad
                if step == 0 { spiral.move(to: CGPoint(x: px, y: py)) }
                else { spiral.addLine(to: CGPoint(x: px, y: py)) }
            }
            ctx.addPath(spiral)
            ctx.strokePath()
            ctx.restoreGState()
            return
        }

        let isDarkEyeArea = (coat == .classicBlack || coat == .siamese || coat == .tabbyMittens || coat == .ragdollTagore)

        // Mode 0b: Milkee .snackMunch happy `> <` & blissful curved foodie eyes during bites!
        if physics.isSoloPlaying && physics.soloPlayKind == .snackMunch && physics.snackCheekPuff > 0.16 {
            if coat == .ragdollTagore {
                RGBA.hex(0x85786E, 0.96).setStroke(in: ctx)
            } else if isDarkEyeArea {
                eyeRGBA.setStroke(in: ctx)
            } else {
                RGBA.hex(0x2B2928, 0.94).setStroke(in: ctx)
            }
            ctx.setLineWidth((coat == .exoticMimi) ? 2.25 : 2.55)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            let bitePulse = abs(sin(physics.snackMunchPhase))
            if physics.snackCheekPuff > 0.34 && bitePulse > 0.42 {
                // Happy `> <` chomping eyes!
                let outerX = sign * ((coat == .exoticMimi) ? 8.2 : 10.6)
                let innerX = -sign * ((coat == .exoticMimi) ? 5.2 : 6.8)
                ctx.move(to: CGPoint(x: outerX, y: -4.4))
                ctx.addQuadCurve(to: CGPoint(x: innerX, y: 0.6), control: CGPoint(x: (outerX + innerX) * 0.5, y: -1.6))
                ctx.addQuadCurve(to: CGPoint(x: outerX, y: 5.2), control: CGPoint(x: (outerX + innerX) * 0.5, y: 2.8))
            } else {
                // Blissful upward-curved `⁀ ⁀` crescent foodie eyes!
                let munchHalfW: CGFloat = (coat == .exoticMimi) ? 8.6 : 11.2
                ctx.move(to: CGPoint(x: -munchHalfW, y: 2.2))
                ctx.addQuadCurve(to: CGPoint(x: munchHalfW, y: 2.2), control: CGPoint(x: 0, y: (coat == .exoticMimi) ? -5.0 : -6.4))
            }
            ctx.strokePath()
            ctx.restoreGState()
            return
        }

        // Mode 1: Happy closed eyes (petting head & Duo snuggle!)
        if physics.isHappyClosedEyes {
            if coat == .ragdollTagore {
                RGBA.hex(0x85786E, 0.96).setStroke(in: ctx)
            } else if isDarkEyeArea {
                eyeRGBA.setStroke(in: ctx)
            } else {
                RGBA.hex(0x2F2D2B, 0.92).setStroke(in: ctx)
            }
            let happyHalfW: CGFloat = (coat == .exoticMimi) ? 8.6 : 11.5
            ctx.setLineWidth((coat == .exoticMimi) ? 2.35 : 2.6)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: -happyHalfW, y: 1.0))
            ctx.addQuadCurve(
                to: CGPoint(x: happyHalfW, y: 1.0),
                control: CGPoint(x: sign * 1.2, y: (coat == .exoticMimi) ? 3.0 : 3.6)
            )
            ctx.strokePath()
            ctx.restoreGState()
            return
        }

        // Mode 2: Blissful half-squint (petting back/body!)
        if physics.isBlissfulSquint {
            let squintHalfW: CGFloat = (coat == .exoticMimi) ? 8.6 : 11.5
            let squintBotY: CGFloat = (coat == .exoticMimi) ? 3.8 : 4.8
            eyeRGBA.setFill(in: ctx)
            let slit = CGMutablePath()
            slit.move(to: CGPoint(x: -squintHalfW, y: -0.5))
            slit.addQuadCurve(to: CGPoint(x: squintHalfW, y: -0.5), control: CGPoint(x: 0, y: 0.6))
            slit.addQuadCurve(to: CGPoint(x: -squintHalfW, y: -0.5), control: CGPoint(x: 0, y: squintBotY))
            slit.closeSubpath()
            ctx.addPath(slit)
            ctx.fillPath()
            if !isDarkEyeArea || coat == .ragdollTagore {
                (coat == .ragdollTagore ? RGBA.hex(0x85786E, 0.94) : RGBA.hex(0x2F2D2B, 0.92)).setStroke(in: ctx)
                ctx.setLineWidth((coat == .exoticMimi) ? 2.0 : 2.2)
                ctx.setLineCap(.round)
                ctx.move(to: CGPoint(x: -squintHalfW, y: -0.5))
                ctx.addQuadCurve(to: CGPoint(x: squintHalfW, y: -0.5), control: CGPoint(x: 0, y: 0.6))
                ctx.strokePath()
            }
            ctx.restoreGState()
            return
        }

        let hunt = max(0, min(1, physics.huntIntensity.value))

        // Subtle feline eye angle (straightens slightly when wide-eyed hunting; rounder horizontal set on Exotic Mimi!)
        let baseEyeAngle: CGFloat = (coat == .exoticMimi) ? 0.025 : 0.06
        ctx.rotate(by: sign * (baseEyeAngle * (1.0 - hunt * 0.6)))

        // Eyes grow rounder & slightly larger in full hunting focus!
        let isSiameseEye = (coat == .siamese && eyeTheme == .siameseBlue)
        let isExoticEye = (coat == .exoticMimi)
        let isNaonaoEye = (coat == .tabbyNaonao)
        let isBritishRound = (coat == .silverShaded || coat == .goldenDatou)
        let isWuhuaEye = (coat == .silverWuhua)
        let isYigeEye = (coat == .chinchillaYige)
        let isDobbyEye = (coat == .munchkinDobby)
        let isTagoreEye = (coat == .ragdollTagore)
        let rx: CGFloat = isWuhuaEye
            ? (12.0 + hunt * 0.9)
            : (isExoticEye ? (9.0 + hunt * 0.85) : (coat == .goldenDatou ? (12.4 + hunt * 1.0) : (isYigeEye ? (12.2 + hunt * 0.9) : (isBritishRound ? (12.2 + hunt * 1.0) : (isTagoreEye ? (12.0 + hunt * 1.0) : (isDobbyEye ? (11.8 + hunt * 1.0) : (isNaonaoEye ? (10.4 + hunt * 0.95) : (isSiameseEye ? 11.4 + hunt * 1.3 : 12.0 + hunt * 1.1))))))))
        let ry: CGFloat = isWuhuaEye
            ? (11.5 + hunt * 1.2)
            : (isExoticEye ? (8.2 + hunt * 1.15) : (isYigeEye ? (11.6 + hunt * 1.2) : (isBritishRound ? (11.6 + hunt * 1.4) : (isTagoreEye ? (11.2 + hunt * 1.3) : (isDobbyEye ? (11.2 + hunt * 1.3) : (isNaonaoEye ? (9.9 + hunt * 1.35) : (isSiameseEye ? 9.8 + hunt * 2.0 : 10.8 + hunt * 1.8)))))))
        let eyeRect = CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)
        let rawClosure = max(0, min(1, physics.effectiveEyeClosure))
        // Exotic Mimi signature: subtle ~1.35pt relaxed upper-lid hood when awake (< 0.6) for that sleepy-bossy Exotic gaze!
        let closure: CGFloat = (isExoticEye && rawClosure < 0.6)
            ? min(1.0, max(rawClosure, (1.35 / (2.0 * ry)) * (1.0 - hunt * 0.65) + rawClosure * 0.86))
            : rawClosure
        let anger = max(0, min(1, physics.angerIntensity.value))

        // Diagonal clip polygon for angry furrowed V-brow so real forehead fur/stripes show through cleanly!
        let angryCut: CGMutablePath? = anger > 0.15 ? {
            let drop = (isExoticEye ? 5.6 : 7.5) * anger
            let topInY: CGFloat = isExoticEye ? -4.8 : -6.5
            let topOutY: CGFloat = isExoticEye ? -5.6 : -7.5
            let cut = CGMutablePath()
            cut.move(to: CGPoint(x: -sign * (rx + 4.0), y: topInY + drop))
            cut.addLine(to: CGPoint(x: sign * (rx + 4.0), y: topOutY))
            cut.addLine(to: CGPoint(x: sign * (rx + 4.0), y: ry + 4.0))
            cut.addLine(to: CGPoint(x: -sign * (rx + 4.0), y: ry + 4.0))
            cut.closeSubpath()
            return cut
        }() : nil

        // Signature dark eyeliner rim on custom home cats (bold #141617 kohl liner for Chinchilla Yige!)
        if isCustomHomeCat(coat) && closure < 0.85 {
            ctx.saveGState()
            if let cut = angryCut {
                ctx.addPath(cut)
                ctx.clip()
            }
            if closure > 0 {
                ctx.clip(to: CGRect(x: -rx - 3, y: -ry - 2 + (2 * ry + 4) * closure,
                                    width: 2 * rx + 6, height: (2 * ry + 4) * (1 - closure)))
            }
            let linerCol: RGBA
            switch coat {
            case .chinchillaYige: linerCol = RGBA.hex(0x141617, 0.96)
            case .silverWuhua:    linerCol = RGBA.hex(0x1B1D1E, 0.90)
            case .exoticMimi:     linerCol = RGBA.hex(0x1A1512, 0.92)
            case .silverShaded:   linerCol = RGBA.hex(0x1C1D1A, 0.92)
            case .goldenDatou:    linerCol = RGBA.hex(0x1E1915, 0.90)
            case .munchkinDobby:  linerCol = RGBA.hex(0x1B1917, 0.90)
            default:              linerCol = RGBA.hex(0x161514, 0.90)
            }
            let linerDx: CGFloat = isYigeEye ? -1.68 : (isExoticEye ? -1.30 : -1.50)
            let linerDy: CGFloat = isYigeEye ? -1.58 : (isExoticEye ? -1.22 : -1.42)
            linerCol.setFill(in: ctx)
            ctx.fillEllipse(in: eyeRect.insetBy(dx: linerDx, dy: linerDy))
            ctx.restoreGState()
        }

        // Clip to the visible opening before painting any iris/pupil pixels.
        // Painting a lid over an antialiased oval leaves a colored fringe.
        if closure < 1 {
            ctx.saveGState()
            ctx.addEllipse(in: eyeRect)
            ctx.clip()

            if closure > 0 {
                ctx.clip(to: CGRect(x: -rx - 2, y: -ry + 2 * ry * closure,
                                    width: 2 * rx + 4, height: 2 * ry * (1 - closure)))
            }
            if let cut = angryCut {
                ctx.addPath(cut)
                ctx.clip()
            }

        // Luminous iris (blitted from @4x 104x104 BGRA8888 sprite cache!)
        if let irisSprite = cachedIrisSprite(for: eyeTheme) {
            ctx.saveGState()
            ctx.translateBy(x: -rx, y: ry)
            ctx.scaleBy(x: 1.0, y: -1.0)
            ctx.draw(irisSprite, in: CGRect(x: 0, y: 0, width: rx * 2.0, height: ry * 2.0))
            ctx.restoreGState()
        } else {
            eyeRGBA.setFill(in: ctx)
            ctx.fill(eyeRect)
        }

        // Pupil morphs smoothly from vertical almond/oval -> HUGE round black boba pupil when hunting!
        let gaze = physics.eyeGaze.point
        let gazeScale: CGFloat = isExoticEye ? 0.74 : (isNaonaoEye ? 0.88 : 1.0)
        let pScale = physics.pupilScale.value
        let isMimiPupil = (isExoticEye || eyeTheme == .mimiCopperAmber)
        let isNaonaoPupil = (isNaonaoEye || eyeTheme == .naonaoJadeGreen)
        let isYigePupil = (isYigeEye || eyeTheme == .yigeEmerald)
        let isDobbyPupil = (isDobbyEye || eyeTheme == .dobbySeafoam)
        let isTagorePupil = (isTagoreEye || eyeTheme == .tagoreOceanBlue)
        let basePupilW: CGFloat = isYigePupil
            ? 6.2
            : (isWuhuaEye ? 14.0 : (isMimiPupil ? 7.4 : (isBritishRound ? 9.4 : (isDobbyPupil ? 8.4 : (isTagorePupil ? 7.8 : (isNaonaoPupil ? 7.6 : 5.0))))))
        let basePupilH: CGFloat = isYigePupil
            ? 13.6
            : (isWuhuaEye ? 16.4 : (isMimiPupil ? 10.5 : (isBritishRound ? 14.6 : (isDobbyPupil ? 13.8 : (isTagorePupil ? 14.0 : (isNaonaoPupil ? 12.4 : 13.5))))))
        let normalW: CGFloat = basePupilW * pScale
        let normalH: CGFloat = basePupilH * min(1.12, pScale)
        let huntDiameter: CGFloat = isWuhuaEye ? 20.2 : (isMimiPupil ? 13.4 : (isNaonaoEye ? 16.8 : 18.8))
        let pupilW = normalW + (huntDiameter - normalW) * hunt
        let pupilH = normalH + (huntDiameter - normalH) * hunt
        // Cross-eyed inward gaze toward nose tip during .noseSnowflake (left pupil +X, right pupil -X, clamped cleanly inside iris!)
        let crossEye = max(0, min(1, physics.crossEyeAmount))
        let crossShiftX: CGFloat = crossEye > 0.01 ? (-sign * 3.4 * crossEye) : 0.0
        let rawPx = gaze.x * (4.2 - hunt * 1.2) * gazeScale + crossShiftX
        let maxPupilOffsetX = max(1.6, rx - max(2.6, pupilW * 0.34))
        let px = crossEye > 0.01 ? max(-maxPupilOffsetX, min(maxPupilOffsetX, rawPx)) : rawPx
        let py = gaze.y * (3.6 - hunt * 1.0) * gazeScale
        let pupilRect = CGRect(x: px - pupilW * 0.5, y: py - pupilH * 0.5, width: pupilW, height: pupilH)
        if eyeTheme == .emeraldSilver {
            // Subtle warm olive-amber inner collar right around the pupil (visible in close-up photo!)
            RGBA.hex(0x6D6A49, 0.55).setFill(in: ctx)
            ctx.fillEllipse(in: pupilRect.insetBy(dx: -1.4, dy: -1.2))
        }
        // Photo-sampled hazel: #DAB257 outside, a narrow #8D9180 ring by the pupil (fast pre-cached radial gradient).
        if eyeTheme == .referenceHazel, let collarGrad = referenceHazelCollarGradient {
            let inRx = max(0.5, pupilW * 0.5)
            let inRy = max(0.5, pupilH * 0.5)
            let outRx = inRx + 2.2
            let outRy = inRy + 2.2
            let innerFrac = min(0.95, (inRx / outRx + inRy / outRy) * 0.5)
            ctx.saveGState()
            ctx.translateBy(x: px, y: py)
            ctx.scaleBy(x: outRx, y: outRy)
            ctx.drawRadialGradient(
                collarGrad,
                startCenter: .zero,
                startRadius: innerFrac,
                endCenter: .zero,
                endRadius: 1.0,
                options: [.drawsBeforeStartLocation]
            )
            ctx.restoreGState()
        }
        catBlackRGBA.setFill(in: ctx)
        ctx.fillEllipse(in: pupilRect)

        // Tiny crisp white specular sparkle dot
        if hunt > 0.25 {
            let glintAlpha = min(1.0, (hunt - 0.25) / 0.55) * 0.92
            ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: glintAlpha)
            let glintR: CGFloat = (isExoticEye ? 1.55 : 2.1) + hunt * (isExoticEye ? 0.65 : 0.9)
            ctx.fillEllipse(in: CGRect(
                x: px - pupilW * 0.22 - glintR * 0.5,
                y: py - pupilH * 0.22 - glintR * 0.5,
                width: glintR * 2,
                height: glintR * 2
            ))
        } else if coat == .silverWuhua {
            // Wuhua's watery twin window catchlights on huge glossy boba pupils (photos 1, 3, 5!)
            ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.95)
            let mainR: CGFloat = 2.15
            ctx.fillEllipse(in: CGRect(
                x: px - 2.6 - mainR,
                y: py - 3.6 - mainR,
                width: mainR * 2,
                height: mainR * 2
            ))
            ctx.setFillColor(red: 0.94, green: 0.99, blue: 0.98, alpha: 0.62)
            let subR: CGFloat = 1.10
            ctx.fillEllipse(in: CGRect(
                x: px + 2.8 - subR,
                y: py + 2.6 - subR,
                width: subR * 2,
                height: subR * 2
            ))
        } else if isMimiPupil {
            // Pinpoint warm catchlight on Mimi's compact glossy copper-amber eyes (Photos 1 & 2!)
            RGBA.hex(0xFFF8EC, 0.94).setFill(in: ctx)
            let glintR: CGFloat = 1.25
            ctx.fillEllipse(in: CGRect(
                x: px - 2.0 - glintR,
                y: py - 2.5 - glintR,
                width: glintR * 2,
                height: glintR * 2
            ))
            RGBA.hex(0xFFDC9E, 0.46).setFill(in: ctx)
            let subR: CGFloat = 0.72
            ctx.fillEllipse(in: CGRect(
                x: px + 1.8 - subR,
                y: py + 1.9 - subR,
                width: subR * 2,
                height: subR * 2
            ))
        } else if isNaonaoPupil {
            // Bright crystal catchlight on Naonao's wide round curious jade eyes (Photo 3!)
            ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.94)
            let glintR: CGFloat = 1.85
            ctx.fillEllipse(in: CGRect(
                x: px - 2.6 - glintR,
                y: py - 3.5 - glintR,
                width: glintR * 2,
                height: glintR * 2
            ))
            ctx.setFillColor(red: 0.96, green: 1.0, blue: 0.95, alpha: 0.56)
            let subR: CGFloat = 0.95
            ctx.fillEllipse(in: CGRect(
                x: px + 2.5 - subR,
                y: py + 2.4 - subR,
                width: subR * 2,
                height: subR * 2
            ))
        } else if coat == .silverShaded {
            // Pinpoint top-rim overhead light reflection right at the upper edge of the dark pupil (matches photo 2!)
            ctx.setFillColor(red: 1.0, green: 0.99, blue: 0.95, alpha: 0.92)
            let glintR: CGFloat = 1.55
            ctx.fillEllipse(in: CGRect(
                x: px + 0.6 - glintR,
                y: py - pupilH * 0.44 - glintR,
                width: glintR * 2,
                height: glintR * 2
            ))
        } else if isTagorePupil {
            // Bright crisp twin white catchlights popping against Tagore's deep sapphire-ocean blue eyes!
            ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.98)
            let mainR: CGFloat = 2.20
            ctx.fillEllipse(in: CGRect(
                x: px - 2.8 - mainR,
                y: py - 3.8 - mainR,
                width: mainR * 2,
                height: mainR * 2
            ))
            ctx.setFillColor(red: 0.94, green: 0.98, blue: 1.0, alpha: 0.72)
            let subR: CGFloat = 1.15
            ctx.fillEllipse(in: CGRect(
                x: px + 2.8 - subR,
                y: py + 2.5 - subR,
                width: subR * 2,
                height: subR * 2
            ))
        } else if isYigePupil || isDobbyPupil || coat == .goldenDatou {
            // Luminous twin crystal catchlights on Yige's emerald, Dobby's seafoam & Datou's lake-green eyes!
            ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.96)
            let mainR: CGFloat = isYigePupil ? 2.05 : 1.90
            ctx.fillEllipse(in: CGRect(
                x: px - 2.6 - mainR,
                y: py - 3.6 - mainR,
                width: mainR * 2,
                height: mainR * 2
            ))
            ctx.setFillColor(red: 0.95, green: 1.0, blue: 0.98, alpha: 0.60)
            let subR: CGFloat = 1.0
            ctx.fillEllipse(in: CGRect(
                x: px + 2.5 - subR,
                y: py + 2.4 - subR,
                width: subR * 2,
                height: subR * 2
            ))
        } else if eyeTheme == .siameseBlue || coat == .tabbyMittens {
            ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.86)
            let glintR: CGFloat = 1.65
            ctx.fillEllipse(in: CGRect(
                x: px - 2.9 - glintR,
                y: py - 3.6 - glintR,
                width: glintR * 2,
                height: glintR * 2
            ))
        }

            ctx.restoreGState()
        }

        // Crisp flat upper-lid lash line along Exotic Mimi's hooded upper eyelid when awake!
        if isExoticEye && closure < 0.85 && anger <= 0.15 {
            let lidY = -ry + 2.0 * ry * closure
            let normY = max(-0.98, min(0.98, lidY / ry))
            let halfChord = rx * sqrt(max(0, 1.0 - normY * normY)) + 0.65
            RGBA.hex(0x1E1815, 0.88).setStroke(in: ctx)
            ctx.setLineWidth(1.50)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: -halfChord, y: lidY))
            ctx.addQuadCurve(to: CGPoint(x: halfChord, y: lidY), control: CGPoint(x: 0, y: lidY - 0.4))
            ctx.strokePath()
        }

        // Curved sleeping eyelids (︶ ︶) for ALL coats when asleep!
        if closure >= 0.85 {
            let lidAlpha = min(1.0, (closure - 0.85) / 0.12) * 0.90
            let lidColor: RGBA
            let lidWidth: CGFloat
            if coat == .exoticMimi {
                lidColor = RGBA.hex(0x221C18, lidAlpha)
                lidWidth = 2.1
            } else if coat == .ragdollTagore {
                // High-contrast warm taupe closed eyelids so sleeping/blinking eyes stay clearly visible over dark charcoal-seal mask!
                lidColor = RGBA.hex(0x85786E, min(1.0, lidAlpha * 1.08))
                lidWidth = 2.2
            } else if !isDarkEyeArea {
                lidColor = RGBA.hex(0x33302E, lidAlpha)
                lidWidth = 2.1
            } else if coat == .tabbyMittens {
                lidColor = RGBA.hex(0x1B1917, lidAlpha)
                lidWidth = 2.3
            } else if coat == .siamese {
                lidColor = RGBA.hex(0x7A6D63, lidAlpha)
                lidWidth = 2.0
            } else {
                lidColor = RGBA.hex(0x6E7378, lidAlpha)
                lidWidth = 2.0
            }
            let sleepHalfW: CGFloat = (coat == .exoticMimi) ? 8.6 : 10.5
            let sleepCtrlY: CGFloat = (coat == .exoticMimi) ? 5.0 : 6.2
            lidColor.setStroke(in: ctx)
            ctx.setLineWidth(lidWidth)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: -sleepHalfW, y: 1.2))
            ctx.addQuadCurve(
                to: CGPoint(x: sleepHalfW, y: 1.2),
                control: CGPoint(x: sign * 0.8, y: sleepCtrlY)
            )
            ctx.strokePath()
        }

        ctx.restoreGState()
    }

    private static func drawWhiskers3D(
        in ctx: CGContext,
        yawRad: CGFloat,
        pitchRad: CGFloat,
        physics: CatPhysics,
        coat: CatCoatTheme
    ) {
        let wiggle = sin(physics.time * 4.5) * (max(physics.petHeadIntensity, physics.petBodyIntensity) * 1.2)
        ctx.saveGState()
        let wRGBA: RGBA
        if coat == .siamese {
            wRGBA = siameseWhiskerRGBA
        } else if coat == .ragdollTagore {
            wRGBA = RGBA.hex(0xFFFFFF, 0.94) // Crisp bright white whiskers popping against dark charcoal-seal mask!
        } else if coat == .exoticMimi {
            wRGBA = RGBA.hex(0xFAF8F2, 0.92) // Crisp long creamy-white drooping Exotic whiskers!
        } else if coat == .chinchillaYige {
            wRGBA = RGBA.hex(0xF6F8FB, 0.88) // Long cool frosted-white Persian whiskers!
        } else if coat == .munchkinDobby {
            wRGBA = RGBA.hex(0xFAF9F5, 0.88)
        } else if coat == .goldenDatou {
            wRGBA = RGBA.hex(0xFBF8F1, 0.86)
        } else if coat == .tabbyMittens || coat == .tabbyNaonao {
            wRGBA = RGBA(0.98, 0.98, 0.96, 0.90) // Crisp bright white whiskers over tabby cheeks!
        } else if coat == .silverWuhua {
            wRGBA = RGBA.hex(0x888E96, 0.56)
        } else if coat == .silverShaded {
            wRGBA = RGBA.hex(0x787E86, 0.58)
        } else if patterned(coat) {
            wRGBA = RGBA.hex(0x8D8170, 0.68)
        } else {
            wRGBA = whiskerRGBA.withAlpha(0.68)
        }
        wRGBA.setStroke(in: ctx)
        ctx.setLineWidth((coat == .exoticMimi || coat == .ragdollTagore) ? 1.22 : ((coat == .tabbyMittens || coat == .tabbyNaonao || coat == .chinchillaYige) ? 1.15 : 1.0))
        ctx.setLineCap(.round)

        if coat == .exoticMimi {
            // Exotic Mimi signature: long creamy-white whiskers emerging from puffy peanut pads and drooping gently downward (+3.5pt lower yEnd!)
            for sign in [-1.0, 1.0] as [CGFloat] {
                let rows: [(CGFloat, CGFloat, CGFloat)] = [
                    (8.4,  49.5, 12.3 + wiggle),
                    (10.8, 52.2, 17.7 + wiggle * 0.5),
                    (13.2, 47.5, 23.1 - wiggle * 0.4)
                ]
                for (y0, xEnd, yEnd) in rows {
                    let p0 = projectHead3D(x: sign * 14.0, y: y0, z: 27.6, yawRad: yawRad, pitchRad: pitchRad).pt
                    let p2 = projectHead3D(x: sign * xEnd, y: yEnd, z: 12.0, yawRad: yawRad, pitchRad: pitchRad).pt
                    let ctrl = CGPoint(x: (p0.x + p2.x) * 0.52, y: (p0.y + p2.y) * 0.5 - 2.4)
                    ctx.move(to: p0)
                    ctx.addQuadCurve(to: p2, control: ctrl)
                }
            }
            ctx.strokePath()
            // Delicate arched creamy-white supraorbital brow whiskers sweeping upward toward inner ear above Mimi's ry=8.2 eyes!
            RGBA.hex(0xFAF8F2, 0.56).setStroke(in: ctx)
            ctx.setLineWidth(0.82)
            for sign in [-1.0, 1.0] as [CGFloat] {
                for (bx0, by0, bx1, by1): (CGFloat, CGFloat, CGFloat, CGFloat) in [
                    (14.4, -9.8, 21.2, -21.2),
                    (17.2, -10.2, 24.4, -19.2)
                ] {
                    let b0 = projectHead3D(x: sign * bx0, y: by0, z: 27.0, yawRad: yawRad, pitchRad: pitchRad).pt
                    let b2 = projectHead3D(x: sign * bx1, y: by1, z: 21.0, yawRad: yawRad, pitchRad: pitchRad).pt
                    let bc = CGPoint(x: b0.x + (b2.x - b0.x) * 0.36, y: (b0.y + b2.y) * 0.52 - 1.4)
                    ctx.move(to: b0)
                    ctx.addQuadCurve(to: b2, control: bc)
                }
            }
            ctx.strokePath()
            ctx.restoreGState()
            return
        }

        // 3D cheek whiskers — when turning left, left whiskers naturally poke past silhouette
        // while right whiskers sweep inward across the cheek (exact Xiaohongshu effect!)
        let whiskerRootX: CGFloat = (coat == .tabbyNaonao) ? 20.5 : (coat == .goldenDatou ? 25.5 : (coat == .chinchillaYige ? 21.5 : 24.0))
        let whiskerEndScale: CGFloat = (coat == .tabbyNaonao) ? 0.91 : ((coat == .chinchillaYige || coat == .ragdollTagore) ? 1.14 : (coat == .goldenDatou ? 1.10 : 1.0))
        for sign in [-1.0, 1.0] as [CGFloat] {
            let rows: [(CGFloat, CGFloat, CGFloat)] = [
                (10.5, 36.5 * whiskerEndScale, 8.8 + wiggle),
                (14.2, 37.8 * whiskerEndScale, 14.2 + wiggle * 0.5),
                (18.0, 35.5 * whiskerEndScale, 19.6 - wiggle * 0.4)
            ]
            for (y0, xEnd, yEnd) in rows {
                let p0 = projectHead3D(x: sign * whiskerRootX, y: y0, z: 23.0, yawRad: yawRad, pitchRad: pitchRad).pt
                let p2 = projectHead3D(x: sign * xEnd, y: yEnd, z: 14.0, yawRad: yawRad, pitchRad: pitchRad).pt
                let ctrl = CGPoint(x: (p0.x + p2.x) * 0.5, y: (p0.y + p2.y) * 0.5 - 0.8)
                ctx.move(to: p0)
                ctx.addQuadCurve(to: p2, control: ctrl)
            }
        }
        ctx.strokePath()
        // Crisp bright white supraorbital brow vibrissae for Ragdoll Tagore & Chinchilla Yige!
        if coat == .ragdollTagore || coat == .chinchillaYige {
            RGBA.hex(0xFFFFFF, coat == .ragdollTagore ? 0.80 : 0.58).setStroke(in: ctx)
            ctx.setLineWidth(0.88)
            for sign in [-1.0, 1.0] as [CGFloat] {
                for (bx0, by0, bx1, by1): (CGFloat, CGFloat, CGFloat, CGFloat) in [
                    (13.8, -11.4, 21.8, -23.0),
                    (16.8, -11.8, 25.4, -20.8)
                ] {
                    let b0 = projectHead3D(x: sign * bx0, y: by0, z: 27.0, yawRad: yawRad, pitchRad: pitchRad).pt
                    let b2 = projectHead3D(x: sign * bx1, y: by1, z: 20.5, yawRad: yawRad, pitchRad: pitchRad).pt
                    let bc = CGPoint(x: b0.x + (b2.x - b0.x) * 0.36, y: (b0.y + b2.y) * 0.52 - 1.5)
                    ctx.move(to: b0)
                    ctx.addQuadCurve(to: b2, control: bc)
                }
            }
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    // MARK: - Front Paws (Idle Sitting & Dynamic Reaching with Signature Outlines / Siamese Socks)

    private static func drawFrontPaws(
        in ctx: CGContext,
        seatX: CGFloat,
        seatY: CGFloat,
        breath: CGFloat,
        physics: CatPhysics,
        coat: CatCoatTheme,
        pawFilter: FrontPawDrawFilter = .all
    ) {
        let leftOverridden = (physics.duoPawOverride.left != nil)
        let rightOverridden = (physics.duoPawOverride.right != nil)
        let drawLeft: Bool
        let drawRight: Bool
        switch pawFilter {
        case .all:
            drawLeft = true
            drawRight = true
        case .skipOverridden:
            drawLeft = !leftOverridden
            drawRight = !rightOverridden
        case .overriddenOnly:
            drawLeft = leftOverridden
            drawRight = rightOverridden
        }
        guard drawLeft || drawRight else { return }

        let lPos = physics.leftPaw.point
        let rPos = physics.rightPaw.point

        let lDist = hypot(lPos.x - CatPhysics.leftPawRest.x, lPos.y - CatPhysics.leftPawRest.y)
        let rDist = hypot(rPos.x - CatPhysics.rightPawRest.x, rPos.y - CatPhysics.rightPawRest.y)

        // Attach to the transformed chest, below the moving face rather than its white blaze.
        let isSiamese = (coat == .siamese)
        let isExotic = (coat == .exoticMimi)
        let isChubby = (coat == .silverShaded)
        let isNaonao = (coat == .tabbyNaonao)
        let isSlim = (coat == .tabbyMittens)
        let isYige = (coat == .chinchillaYige)
        let isDobby = (coat == .munchkinDobby)
        let isDatou = (coat == .goldenDatou)
        let isTagore = (coat == .ragdollTagore)
        let isCustomCat = isCustomHomeCat(coat)
        let siameseLift: CGFloat = isSiamese ? -3.0 : 0.0
        let lie = max(0, min(1, physics.lieIntensity.value))
        let lieS = lie * lie * (3.0 - 2.0 * lie)
        // When curling into a cozy sleeping ball, tuck front legs neatly inward underneath the chin (揣手手)!
        let idleTopX: CGFloat = (isDatou ? 23.8 : (isExotic ? 22.8 : (isYige ? 21.5 : (isTagore ? 20.8 : (isChubby ? 20.5 : (isDobby ? 19.2 : (isNaonao ? 15.2 : (isSlim ? 15.2 : (isSiamese ? 16.5 : 18.0))))))))) - lieS * (isDatou ? 5.2 : (isDobby ? 4.5 : 5.0))
        let idleBotX: CGFloat = (isDatou ? 21.6 : (isExotic ? 20.6 : (isYige ? 19.2 : (isTagore ? 18.6 : (isChubby ? 18.5 : (isDobby ? 17.2 : (isNaonao ? 13.8 : (isSlim ? 14.0 : (isSiamese ? 15.0 : 16.0))))))))) - lieS * (isDatou ? 4.6 : (isDobby ? 4.0 : 4.5))
        let idleBotY: CGFloat = isDobby
            ? (seatY + 9.5 - lieS * 3.0)
            : (seatY + (isExotic ? 11.2 : (isDatou ? 11.6 : 12.0)) - lieS * 4.0)

        if isCustomCat {
            // Unified continuous arm rendering for all custom home cats
            let customStartW: CGFloat
            let customEndW: CGFloat
            switch coat {
            case .exoticMimi:     customStartW = 21.6; customEndW = 19.2
            case .goldenDatou:    customStartW = 20.4; customEndW = 17.8
            case .chinchillaYige: customStartW = 18.8; customEndW = 16.4
            case .silverShaded:   customStartW = 18.0; customEndW = 15.0
            case .ragdollTagore:  customStartW = 17.6; customEndW = 14.6
            case .munchkinDobby:  customStartW = 17.2; customEndW = 14.8
            case .tabbyMittens:   customStartW = 15.0; customEndW = 12.6
            case .tabbyNaonao:    customStartW = 13.0; customEndW = 11.2
            default:              customStartW = 16.5; customEndW = 14.0
            }
            func customShoulder(_ x: CGFloat) -> CGPoint {
                let sy = physics.bodySquash.value * (1.0 - lieS * 0.42)
                let sx = (1.0 + (1.0 - physics.bodySquash.value) * 0.55) * (1.0 + lieS * 0.03)
                let c = cos(physics.bodyTilt.value), s = sin(physics.bodyTilt.value)
                let baseUp: CGFloat = isDobby
                    ? (17.5 - lieS * 11.0)
                    : ((isExotic ? 28.0 : 31.0) - lieS * (isExotic ? 21.0 : 24.0))
                let headDrop = headLift(for: coat)
                let faceBottom = 126 + headDrop + physics.headOffsetY.value + physics.headPitch.value * 4.8 + breath * 1.1 + (isExotic ? 40.0 : (isDobby ? 36.0 : 42.0))
                let rawY = max(seatY + x * sx * s - baseUp * sy * c, faceBottom)
                let clampedY = isDobby ? min(idleBotY - 8.5, rawY) : rawY
                return CGPoint(
                    x: seatX + x * sx * c + baseUp * sy * s,
                    y: clampedY
                )
            }
            let leftShoulder = customShoulder(-idleTopX)
            let rightShoulder = customShoulder(idleTopX)
            let idleHideLieS: CGFloat = isDobby ? 0.62 : 0.78
            let elbowLift: CGFloat = isDobby ? 2.5 : 6.0

            if drawLeft {
                let leftActive = lDist >= 6.0 || physics.leftPawOnMouse || physics.leftPawTyping || leftOverridden
                if lieS < idleHideLieS || leftActive {
                    let lReach = min(1.0, max(0.0, (lDist - 1.0) / 10.0))
                    let lIdleEnd = CGPoint(x: seatX - idleBotX, y: idleBotY)
                    let lEnd = CGPoint(
                        x: lIdleEnd.x + (lPos.x - lIdleEnd.x) * lReach,
                        y: lIdleEnd.y + (lPos.y - lIdleEnd.y) * lReach
                    )
                    let lMid = CGPoint(
                        x: (leftShoulder.x + lEnd.x) * 0.5 - (physics.leftPawOnMouse ? 8.0 : 4.0) * lReach,
                        y: (leftShoulder.y + lEnd.y) * 0.5 - elbowLift * lReach
                    )
                    drawLimb(
                        in: ctx,
                        start: leftShoulder,
                        control: lMid,
                        end: lEnd,
                        startWidth: customStartW,
                        endWidth: customEndW,
                        outlineOnLeftSide: false,
                        outlineAlpha: 0.78,
                        coat: coat
                    )
                }
            }

            if drawRight {
                let rightActive = rDist >= 6.0 || physics.rightPawTyping || rightOverridden
                if lieS < idleHideLieS || rightActive {
                    let rReach = min(1.0, max(0.0, (rDist - 1.0) / 10.0))
                    let rIdleEnd = CGPoint(x: seatX + idleBotX, y: idleBotY)
                    let rEnd = CGPoint(
                        x: rIdleEnd.x + (rPos.x - rIdleEnd.x) * rReach,
                        y: rIdleEnd.y + (rPos.y - rIdleEnd.y) * rReach
                    )
                    let rMid = CGPoint(
                        x: (rightShoulder.x + rEnd.x) * 0.5 + 4.0 * rReach,
                        y: (rightShoulder.y + rEnd.y) * 0.5 - elbowLift * rReach
                    )
                    drawLimb(
                        in: ctx,
                        start: rightShoulder,
                        control: rMid,
                        end: rEnd,
                        startWidth: customStartW,
                        endWidth: customEndW,
                        outlineOnLeftSide: true,
                        outlineAlpha: 0.78,
                        coat: coat
                    )
                }
            }
            return
        }

        let limbStartW: CGFloat = isSiamese ? 16.5 : 18.0
        let limbEndW: CGFloat = isSiamese ? 12.5 : 13.5
        func shoulder(_ x: CGFloat) -> CGPoint {
            let sy = physics.bodySquash.value * (1.0 - lieS * 0.42)
            let sx = (1.0 + (1.0 - physics.bodySquash.value) * 0.55) * (1.0 + lieS * 0.03)
            let c = cos(physics.bodyTilt.value), s = sin(physics.bodyTilt.value)
            let baseUp: CGFloat = (isSiamese ? 31.0 : 30.0) - lieS * 24.0
            let faceBottom = 126 + siameseLift + physics.headOffsetY.value + physics.headPitch.value * 4.8 + breath * 1.1 + 42
            return CGPoint(x: seatX + x * sx * c + baseUp * sy * s,
                           y: max(seatY + x * sx * s - baseUp * sy * c, faceBottom))
        }
        let leftShoulder = shoulder(-idleTopX)
        let rightShoulder = shoulder(idleTopX)

        // Left arm
        if drawLeft {
            if lDist < 6.0 && !physics.leftPawOnMouse && !physics.leftPawTyping && !leftOverridden {
                if lieS < 0.78 {
                    drawIdleFrontLeg(in: ctx, top: leftShoulder, bottom: CGPoint(x: seatX - idleBotX, y: idleBotY), isLeft: true, coat: coat)
                }
            } else {
                let mid = CGPoint(
                    x: (leftShoulder.x + lPos.x) * 0.5 - (physics.leftPawOnMouse ? 8 : 4),
                    y: (leftShoulder.y + lPos.y) * 0.5 - 6
                )
                drawLimb(
                    in: ctx,
                    start: leftShoulder,
                    control: mid,
                    end: lPos,
                    startWidth: limbStartW,
                    endWidth: limbEndW,
                    outlineOnLeftSide: false,
                    outlineAlpha: 0.78,
                    coat: coat
                )
            }
        }

        // Right arm
        if drawRight {
            if rDist < 6.0 && !physics.rightPawTyping && !rightOverridden {
                if lieS < 0.78 {
                    drawIdleFrontLeg(in: ctx, top: rightShoulder, bottom: CGPoint(x: seatX + idleBotX, y: idleBotY), isLeft: false, coat: coat)
                }
            } else {
                let mid = CGPoint(
                    x: (rightShoulder.x + rPos.x) * 0.5 + 4,
                    y: (rightShoulder.y + rPos.y) * 0.5 - 6
                )
                drawLimb(
                    in: ctx,
                    start: rightShoulder,
                    control: mid,
                    end: rPos,
                    startWidth: limbStartW,
                    endWidth: limbEndW,
                    outlineOnLeftSide: true,
                    outlineAlpha: 0.78,
                    coat: coat
                )
            }
        }
    }

    /// Signature tucked sitting front legs (black with mint lines OR Siamese cream-to-chocolate socks!)
    private static func drawIdleFrontLeg(in ctx: CGContext, top: CGPoint, bottom: CGPoint, isLeft: Bool, coat: CatCoatTheme) {
        let sign: CGFloat = isLeft ? -1.0 : 1.0
        ctx.saveGState()

        if coat == .siamese {
            // Creamy upper leg dipping smoothly into adorable seal-point chocolate socks resting on the keyboard!
            let legRect = CGRect(x: bottom.x - 7.5, y: top.y, width: 15.0, height: bottom.y - top.y + 5.0)
            let legPath = CGPath(roundedRect: legRect, cornerWidth: 6.5, cornerHeight: 6.5, transform: nil)
            ctx.saveGState()
            ctx.addPath(legPath)
            ctx.clip()
            if let grad = siameseLegGradient {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: top.x, y: top.y),
                    end: CGPoint(x: bottom.x, y: bottom.y + 5.0),
                    options: []
                )
            }
            ctx.restoreGState()
        }

        if coat == .tabbyMittens {
            // Dark striped tabby upper leg + crisp snow-white mitten socks resting on the keyboard!
            let legRect = CGRect(x: bottom.x - 6.8, y: top.y + 3.0, width: 13.6, height: bottom.y - top.y)
            let legPath = CGPath(roundedRect: legRect, cornerWidth: 6.0, cornerHeight: 6.0, transform: nil)
            limbRGBA(coat).setFill(in: ctx)
            ctx.addPath(legPath)
            ctx.fillPath()
            // Dark tabby arm bands
            RGBA.hex(0x1B1A18, 0.85).setStroke(in: ctx)
            ctx.setLineWidth(2.6)
            for ry: CGFloat in [top.y + 13.0, top.y + 21.0] {
                ctx.move(to: CGPoint(x: bottom.x - 6.0, y: ry))
                ctx.addLine(to: CGPoint(x: bottom.x + 6.0, y: ry))
            }
            ctx.strokePath()
        }

        if patterned(coat) || coat == .classicBlack {
            let cuffW: CGFloat = coat == .exoticMimi
                ? 19.6
                : (coat == .silverShaded ? 17.5 : (coat == .silverWuhua ? 15.8 : (coat == .tabbyNaonao ? 12.6 : (coat == .tabbyMittens ? 14.6 : 15.0))))
            let cuffH: CGFloat = coat == .exoticMimi ? 16.5 : (coat == .tabbyNaonao ? 18.8 : (coat == .tabbyMittens ? 19.5 : 18.0))
            let cuff = CGRect(x: bottom.x - cuffW * 0.5, y: bottom.y - (cuffH - 5.0), width: cuffW, height: cuffH)
            let cuffPath = CGPath(roundedRect: cuff, cornerWidth: cuffW * 0.44, cornerHeight: cuffW * 0.44, transform: nil)
            if coat == .classicBlack {
                ctx.saveGState()
                blackOutlineRGBA.setStroke(in: ctx)
                ctx.setLineWidth(blackOutlineWidth * 1.8)
                ctx.setLineCap(.round)
                ctx.addArc(center: CGPoint(x: bottom.x, y: bottom.y - 1.5), radius: 7.2, startAngle: 0.15, endAngle: .pi - 0.15, clockwise: false)
                ctx.strokePath()
                ctx.restoreGState()
            }
            pawRGBA(coat).setFill(in: ctx)
            ctx.addPath(cuffPath)
            ctx.fillPath()
            if coat == .silverWuhua {
                // Cute mangosteen toe-cleft lines on Wuhua's neatly together white front paws (photo 2!)
                RGBA.hex(0x9DA3AC, 0.48).setStroke(in: ctx)
                ctx.setLineWidth(1.0)
                ctx.setLineCap(.round)
                for dx: CGFloat in [-2.3, 2.3] {
                    ctx.move(to: CGPoint(x: bottom.x + dx, y: bottom.y + 0.5))
                    ctx.addLine(to: CGPoint(x: bottom.x + dx, y: bottom.y + 4.5))
                }
                ctx.strokePath()
            }
        }
        let lineRGBA = (coat == .siamese) ? siameseCreaseRGBA : (coat == .classicBlack ? blackOutlineRGBA.withAlpha(0.75) : creaseRGBA(coat))
        lineRGBA.setStroke(in: ctx)
        ctx.setLineWidth(1.45)
        ctx.setLineCap(.round)

        // Outer separation crease
        ctx.move(to: CGPoint(x: top.x + sign * 8.5, y: top.y))
        ctx.addQuadCurve(
            to: CGPoint(x: bottom.x + sign * 7.5, y: bottom.y - 1),
            control: CGPoint(x: top.x + sign * 9.5, y: (top.y + bottom.y) * 0.5)
        )
        // Inner separation crease
        ctx.move(to: CGPoint(x: top.x - sign * 7.0, y: top.y + 4))
        ctx.addQuadCurve(
            to: CGPoint(x: bottom.x - sign * 6.0, y: bottom.y - 1),
            control: CGPoint(x: top.x - sign * 6.5, y: (top.y + bottom.y) * 0.5)
        )
        ctx.strokePath()
        ctx.restoreGState()
    }

    /// Smooth tapered limb + plump rounded paw (matte black OR Siamese cream-to-espresso chocolate socks!)
    private static func drawLimb(
        in ctx: CGContext,
        start: CGPoint,
        control: CGPoint,
        end: CGPoint,
        startWidth: CGFloat,
        endWidth: CGFloat,
        outlineOnLeftSide: Bool,
        outlineAlpha: CGFloat,
        coat: CatCoatTheme
    ) {
        let steps = 14
        let count = steps + 1
        withUnsafeTemporaryAllocation(of: CGPoint.self, capacity: count * 2) { buf in
            for i in 0...steps {
                let t = CGFloat(i) / CGFloat(steps)
                let p = quadPoint(start, control, end, t: t)
                let tan = quadTangent(start, control, end, t: t)
                let len = max(0.001, hypot(tan.x, tan.y))
                let nx = -tan.y / len
                let ny = tan.x / len
                let halfW = (startWidth + (endWidth - startWidth) * t) * 0.5
                buf[i] = CGPoint(x: p.x + nx * halfW, y: p.y + ny * halfW)
                buf[count + i] = CGPoint(x: p.x - nx * halfW, y: p.y - ny * halfW)
            }

            let limbPath = CGMutablePath()
            limbPath.move(to: buf[0])
            for idx in 1..<count { limbPath.addLine(to: buf[idx]) }
            for idx in stride(from: count - 1, through: 0, by: -1) { limbPath.addLine(to: buf[count + idx]) }
            let tangent = quadTangent(start, control, end, t: 0)
            let length = max(0.001, hypot(tangent.x, tangent.y))
            limbPath.addQuadCurve(to: buf[0], control: CGPoint(
                x: start.x - tangent.x / length * startWidth * 0.5,
                y: start.y - tangent.y / length * startWidth * 0.5
            ))
            limbPath.closeSubpath()

            let pawR = endWidth * 0.58
            let pawRect = CGRect(x: end.x - pawR, y: end.y - pawR * 0.85, width: pawR * 2, height: pawR * 1.7)
            let limbSpan = max(14.0, hypot(end.x - start.x, end.y - start.y))
            let cuffEndScale = min(1.0, max(0.55, (limbSpan - pawR * 0.88) / (0.78 * limbSpan)))
            let cuffGradEnd = CGPoint(
                x: start.x + (end.x - start.x) * cuffEndScale,
                y: start.y + (end.y - start.y) * cuffEndScale
            )
            func drawFeatheredMittenCuff(_ cuffGrad: CGGradient?) {
                let first = max(1, Int(CGFloat(steps) * 0.46))
                let cuff = CGMutablePath()
                cuff.move(to: buf[first])
                for idx in (first + 1)..<count { cuff.addLine(to: buf[idx]) }
                for idx in stride(from: count - 1, through: first, by: -1) { cuff.addLine(to: buf[count + idx]) }
                cuff.closeSubpath()
                ctx.saveGState()
                ctx.addPath(cuff)
                ctx.clip()
                if let cuffGrad {
                    ctx.drawLinearGradient(cuffGrad, start: start, end: cuffGradEnd, options: [.drawsAfterEndLocation])
                }
                ctx.restoreGState()
                pawRGBA(coat).setFill(in: ctx)
                ctx.fillEllipse(in: pawRect)
            }

            ctx.saveGState()
            if coat == .classicBlack {
                blackOutlineRGBA.setStroke(in: ctx)
                ctx.setLineWidth(blackOutlineWidth * 2.0)
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                let startIdx = 2
                if count > startIdx + 1 {
                    ctx.move(to: buf[startIdx])
                    for idx in (startIdx + 1)..<count { ctx.addLine(to: buf[idx]) }
                    ctx.strokePath()
                    ctx.move(to: buf[count + startIdx])
                    for idx in (startIdx + 1)..<count { ctx.addLine(to: buf[count + idx]) }
                    ctx.strokePath()
                }
                ctx.strokeEllipse(in: pawRect)
            }
            if isCustomHomeCat(coat) {
                // Custom home cats (.silverWuhua, .silverShaded, .tabbyMittens, .tabbyNaonao, .exoticMimi):
                // Upper arm melts seamlessly from alpha=0 at shoulder into chest fur!
                let customGrad: CGGradient?
                switch coat {
                case .silverWuhua:    customGrad = silverWuhuaLimbGradient
                case .silverShaded:   customGrad = silverShadedLimbGradient
                case .exoticMimi:     customGrad = exoticMimiLimbGradient
                case .tabbyNaonao:    customGrad = tabbyNaonaoLimbGradient
                case .chinchillaYige: customGrad = chinchillaYigeLimbGradient
                case .munchkinDobby:  customGrad = munchkinDobbyLimbGradient
                case .goldenDatou:    customGrad = goldenDatouLimbGradient
                case .ragdollTagore:  customGrad = ragdollTagoreLimbGradient
                default:              customGrad = tabbyMittensLimbGradient
                }
                ctx.saveGState()
                ctx.addPath(limbPath)
                ctx.clip()
                if let grad = customGrad {
                    ctx.drawLinearGradient(grad, start: start, end: end, options: [.drawsAfterEndLocation])
                }
                if coat == .tabbyMittens {
                    // Tabby arm stripes along the opaque lower-mid sleeve before the white mitten cuff
                    RGBA.hex(0x191816, 0.86).setStroke(in: ctx)
                    ctx.setLineWidth(3.1)
                    for idx in [5, 8] where idx < count {
                        ctx.move(to: buf[idx])
                        ctx.addLine(to: buf[count + idx])
                    }
                    ctx.strokePath()
                } else if coat == .munchkinDobby {
                    // Dobby's 2 soft smoky-brown tabby arm rings (#4E463E) across stubby pewter radish forelegs!
                    RGBA.hex(0x4E463E, 0.84).setStroke(in: ctx)
                    ctx.setLineWidth(2.8)
                    ctx.setLineCap(.round)
                    for idx in [5, 8] where idx < count {
                        ctx.move(to: buf[idx])
                        ctx.addLine(to: buf[count + idx])
                    }
                    ctx.strokePath()
                } else if coat == .exoticMimi || coat == .tabbyNaonao {
                    // 3 bold dark tabby rings wrapping across both idle and active arms!
                    let ringColor = (coat == .exoticMimi) ? RGBA.hex(0x211B16, 0.86) : RGBA.hex(0x1D1915, 0.86)
                    ringColor.setStroke(in: ctx)
                    ctx.setLineWidth(coat == .exoticMimi ? 3.2 : 3.0)
                    ctx.setLineCap(.round)
                    for idx in [4, 7, 10] where idx < count {
                        let a = buf[idx]
                        let b = buf[count + idx]
                        let tanDir = quadTangent(start, control, end, t: CGFloat(idx) / CGFloat(steps))
                        let tLen = max(0.001, hypot(tanDir.x, tanDir.y))
                        let bow = CGPoint(
                            x: (a.x + b.x) * 0.5 + (tanDir.x / tLen) * 1.6,
                            y: (a.y + b.y) * 0.5 + (tanDir.y / tLen) * 1.6
                        )
                        ctx.move(to: a)
                        ctx.addQuadCurve(to: b, control: bow)
                    }
                    ctx.strokePath()
                }
                ctx.restoreGState()

                if coat == .exoticMimi || coat == .goldenDatou {
                    // Exotic Mimi & Golden Datou: NO white mittens! Thick solid bear-paws + 3 vertical toe-cleft lines!
                    let bearPawW = max(coat == .exoticMimi ? 19.6 : 18.8, endWidth * 1.06)
                    let bearPawH = min(coat == .exoticMimi ? 16.5 : 16.0, endWidth * 0.86)
                    let bearPawRect = CGRect(x: end.x - bearPawW * 0.5, y: end.y - bearPawH * 0.5, width: bearPawW, height: bearPawH)
                    pawRGBA(coat).setFill(in: ctx)
                    ctx.fillEllipse(in: bearPawRect)
                    (coat == .goldenDatou ? RGBA.hex(0x8D7050, 0.52) : RGBA.hex(0x3B2818, 0.50)).setStroke(in: ctx)
                    ctx.setLineWidth(1.05)
                    ctx.strokeEllipse(in: bearPawRect)

                    (coat == .goldenDatou ? RGBA.hex(0x4A3C2F, 0.82) : RGBA.hex(0x2B2018, 0.80)).setStroke(in: ctx)
                    ctx.setLineWidth(1.28)
                    ctx.setLineCap(.round)
                    for dx: CGFloat in [-3.6, 0.0, 3.6] {
                        ctx.move(to: CGPoint(x: end.x + dx, y: end.y + 0.2))
                        ctx.addLine(to: CGPoint(x: end.x + dx, y: end.y + bearPawH * 0.45))
                    }
                    ctx.strokePath()
                } else if coat == .tabbyNaonao {
                    // Naonao: NO tall white socks! Slender olive-taupe paw with ONLY shallow snow-white French-tip toes (#FAF9F5) along front edge!
                    let naoPawW = max(12.6, endWidth * 1.12)
                    let naoPawH = naoPawW * 0.86
                    let naoPawRect = CGRect(x: end.x - naoPawW * 0.5, y: end.y - naoPawH * 0.5, width: naoPawW, height: naoPawH)
                    RGBA.hex(0x746A58).setFill(in: ctx)
                    ctx.fillEllipse(in: naoPawRect)
                    ctx.saveGState()
                    ctx.addEllipse(in: naoPawRect)
                    ctx.clip()
                    pawRGBA(coat).setFill(in: ctx)
                    let naoR = naoPawW * 0.5
                    for (dx, dy, rxT, ryT): (CGFloat, CGFloat, CGFloat, CGFloat) in [
                        (-naoR * 0.50, naoR * 0.48, naoR * 0.40, naoR * 0.42),
                        ( 0.0,         naoR * 0.54, naoR * 0.42, naoR * 0.44),
                        ( naoR * 0.50, naoR * 0.48, naoR * 0.40, naoR * 0.42)
                    ] {
                        ctx.fillEllipse(in: CGRect(x: end.x + dx - rxT, y: end.y + dy - ryT, width: rxT * 2.0, height: ryT * 2.0))
                    }
                    RGBA.hex(0x9E9890, 0.55).setStroke(in: ctx)
                    ctx.setLineWidth(0.95)
                    ctx.setLineCap(.round)
                    for dx: CGFloat in [-pawR * 0.26, pawR * 0.26] {
                        ctx.move(to: CGPoint(x: end.x + dx, y: end.y + pawR * 0.22))
                        ctx.addLine(to: CGPoint(x: end.x + dx, y: end.y + pawR * 0.82))
                    }
                    ctx.strokePath()
                    ctx.restoreGState()
                } else {
                    // Smooth feathered mitten-cuff transition (~0.60 -> 0.78) along start -> end + solid rounded paw tip!
                    let cuffGrad: CGGradient?
                    switch coat {
                    case .tabbyMittens:   cuffGrad = tabbyMittensCuffGradient
                    case .silverShaded:   cuffGrad = silverShadedCuffGradient
                    case .munchkinDobby:  cuffGrad = munchkinDobbyCuffGradient
                    case .ragdollTagore:  cuffGrad = ragdollTagoreCuffGradient
                    default:              cuffGrad = silverWuhuaCuffGradient
                    }
                    drawFeatheredMittenCuff(cuffGrad)
                    if coat == .ragdollTagore {
                        // Subtle warm taupe rim on Tagore's crisp snow-white mittens so they stay legible over his white chest ruff!
                        RGBA.hex(0xA89C92, 0.55).setStroke(in: ctx)
                        ctx.setLineWidth(1.05)
                        ctx.strokeEllipse(in: pawRect)
                    }
                }

                if (coat == .silverShaded || coat == .chinchillaYige) && end.y < start.y - 6.0 {
                    // Crisp soft plush contour when lifting white/frosted paw up over chest/chin!
                    RGBA.hex(0x838A94, 0.58).setStroke(in: ctx)
                    ctx.setLineWidth(1.1)
                    ctx.setLineCap(.round)
                    ctx.strokeEllipse(in: pawRect)
                }

                if coat == .silverWuhua || coat == .chinchillaYige {
                    // Subtle soft silver-grey contour around snow-white/frosted arm & paw
                    RGBA.hex(coat == .chinchillaYige ? 0x9099A6 : 0x9EA4AE, 0.54).setStroke(in: ctx)
                    ctx.setLineWidth(1.1)
                    ctx.setLineCap(.round)
                    let outerBase = outlineOnLeftSide ? count : 0
                    if count > 5 {
                        ctx.move(to: buf[outerBase + 4])
                        for idx in 5..<count { ctx.addLine(to: buf[outerBase + idx]) }
                        ctx.strokePath()
                    }
                    ctx.strokeEllipse(in: pawRect)

                    // Soft toe-cleft lines on white/frosted front paws
                    RGBA.hex(0x9DA3AC, 0.48).setStroke(in: ctx)
                    ctx.setLineWidth(1.0)
                    ctx.setLineCap(.round)
                    for dx: CGFloat in [-2.4, 2.4] {
                        ctx.move(to: CGPoint(x: end.x + dx, y: end.y + 0.5))
                        ctx.addLine(to: CGPoint(x: end.x + dx, y: end.y + 4.5))
                    }
                    ctx.strokePath()
                }
            } else if coat != .siamese {
                let useDarkArmSleeve = (coat == .tabbyMittens || coat == .silverShaded || !patterned(coat))
                (useDarkArmSleeve ? limbRGBA(coat) : pawRGBA(coat)).setFill(in: ctx)
                ctx.addPath(limbPath)
                ctx.fillPath()
                if !patterned(coat) { ctx.fillEllipse(in: pawRect) }
                if patterned(coat) {
                    drawFeatheredMittenCuff(classicMittenCuffGradient)
                }
            } else {
                // Siamese chocolate-dipped socks gradient along the limb!
                // Starts transparent at shoulder (0.0) so it melts 100% seamlessly into the creamy chest!
                ctx.saveGState()
                ctx.addPath(limbPath)
                ctx.clip()
                if let grad = siameseLimbGradient {
                    ctx.drawLinearGradient(grad, start: start, end: end, options: [.drawsAfterEndLocation])
                }
                ctx.restoreGState()

                // Solid rich espresso-chocolate rounded paw tip (no winding-rule overlap artifacts!)
                siamesePointRGBA.setFill(in: ctx)
                ctx.fillEllipse(in: pawRect)

                // Clean outer edge outline on Siamese arm (fading in below shoulder) so it reads crisply over light backgrounds
                siameseOutlineRGBA.withAlpha(0.72).setStroke(in: ctx)
                ctx.setLineWidth(1.25)
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                let outerBase = outlineOnLeftSide ? count : 0
                if count > 4 {
                    ctx.move(to: buf[outerBase + 3])
                    for idx in 4..<(count - 1) { ctx.addLine(to: buf[outerBase + idx]) }
                    ctx.strokePath()
                }
            }

            // Crisp separation stroke along upper-to-mid arm where it crosses the torso
            let highlightBase = outlineOnLeftSide ? 0 : count
            if count > 6 && coat != .classicBlack {
                let strokeRGBA: RGBA
                if coat == .siamese {
                    strokeRGBA = siameseOutlineRGBA.withAlpha(siameseOutlineRGBA.a * outlineAlpha * 0.78)
                } else {
                    let base = creaseRGBA(coat)
                    strokeRGBA = base.withAlpha(base.a * outlineAlpha * 0.9)
                }
                strokeRGBA.setStroke(in: ctx)
                ctx.setLineWidth(1.35)
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                let startIdx = isCustomHomeCat(coat) ? 4 : 2
                let endIdx = Int(CGFloat(count - 1) * 0.68)
                ctx.move(to: buf[highlightBase + startIdx])
                for idx in (startIdx + 1)...endIdx {
                    ctx.addLine(to: buf[highlightBase + idx])
                }
                ctx.strokePath()
            }
            ctx.restoreGState()
        }
    }

    // MARK: - Floating Mechanical Keycap Popups

    private static func drawFloatingKeycaps(in ctx: CGContext, physics: CatPhysics) {
        let isFlipped = CatSettings.shared.flipHorizontal
        for badge in physics.floatingKeycaps {
            let progress = badge.age / badge.lifetime
            // Spring pop-in scale (starts crisp and readable immediately!)
            let scale: CGFloat
            if badge.age < 0.09 {
                let t = badge.age / 0.09
                scale = 0.72 + 0.38 * sin(t * .pi * 0.65)
            } else if badge.age < 0.18 {
                let t = (badge.age - 0.09) / 0.09
                scale = 1.10 - 0.10 * t
            } else {
                scale = 1.0
            }

            let alpha: CGFloat = progress < 0.62 ? 1.0 : max(0, 1.0 - (progress - 0.62) / 0.38)
            let styleID = badge.label.count <= 1 ? 0 : 1
            let tl = cachedTextLine(badge.label, styleID: styleID)
            let w: CGFloat = max(23, ceil(tl.width) + 12)
            let h: CGFloat = 22

            ctx.saveGState()
            ctx.setAlpha(alpha)
            ctx.translateBy(x: badge.position.x, y: badge.position.y)
            ctx.rotate(by: badge.rotation)
            ctx.scaleBy(x: isFlipped ? -scale : scale, y: scale)

            // 3D bottom keycap edge / shadow
            let baseRect = CGRect(x: -w * 0.5, y: -h * 0.5 + 2.5, width: w, height: h)
            let basePath = CGPath(roundedRect: baseRect, cornerWidth: 5.5, cornerHeight: 5.5, transform: nil)
            ctx.setFillColor(red: 0.15, green: 0.15, blue: 0.17, alpha: 0.95)
            ctx.addPath(basePath)
            ctx.fillPath()

            // Crisp white mechanical keycap top face
            let faceRect = CGRect(x: -w * 0.5, y: -h * 0.5, width: w, height: h)
            let facePath = CGPath(roundedRect: faceRect, cornerWidth: 5.2, cornerHeight: 5.2, transform: nil)
            ctx.setFillColor(red: 0.975, green: 0.972, blue: 0.952, alpha: 1.0)
            ctx.addPath(facePath)
            ctx.fillPath()

            ctx.setStrokeColor(red: 0.16, green: 0.16, blue: 0.18, alpha: 1.0)
            ctx.setLineWidth(1.45)
            ctx.addPath(facePath)
            ctx.strokePath()

            // Centered bold key label via cached CoreText CTLine (zero allocations!)
            drawCenteredTextLine(tl, in: ctx, centerX: 0, centerY: 0, yOffset: -0.5)

            ctx.restoreGState()
        }
    }

    // MARK: - Solo Play Vector Props (Yarn Ball & Butterfly)

    private static func soloPropAlpha(progress: CGFloat, fadeIn: CGFloat = 0.10, fadeOut: CGFloat = 0.12) -> CGFloat {
        let p = max(0, min(1, progress))
        if p < fadeIn {
            let u = p / max(0.001, fadeIn)
            return u * u * (3.0 - 2.0 * u)
        }
        if p > 1.0 - fadeOut {
            let u = max(0, (1.0 - p) / max(0.001, fadeOut))
            return u * u * (3.0 - 2.0 * u)
        }
        return 1.0
    }

    private static func drawSoloPlayProps(
        in ctx: CGContext,
        physics: CatPhysics,
        coat: CatCoatTheme,
        headCenter: CGPoint
    ) {
        switch physics.soloPlayKind {
        case .yarnBall:
            drawSoloYarnBall(in: ctx, physics: physics)
        case .butterflyChase:
            drawSoloButterfly(in: ctx, physics: physics)
        case .snackMunch:
            drawSoloSnackMunch(in: ctx, physics: physics, coat: coat, headCenter: headCenter)
        case .ornamentBat, .giftUnwrap:
            if CatSettings.shared.effectiveChristmasActive {
                ChristmasStageRenderer.drawSoloFestivePlayProps(in: ctx, physics: physics, coat: coat, headCenter: headCenter)
            }
        default:
            break
        }
    }

    // MARK: - Milkee Exclusive 1: .snackMunch (掏出一把猫粮塞嘴里吃)

    private static func drawSnackMunchMouth(
        in ctx: CGContext,
        yawRad: CGFloat,
        pitchRad: CGFloat,
        physics: CatPhysics,
        coat: CatCoatTheme
    ) {
        let chew = abs(sin(physics.snackMunchPhase))
        let puff = max(0, min(1, physics.snackCheekPuff))

        let philtrumTop = projectHead3D(x: 0, y: 12.1, z: 30.0, yawRad: yawRad, pitchRad: pitchRad).pt
        let lipCenter   = projectHead3D(x: 0, y: 14.3 - chew * 0.5, z: 30.1, yawRad: yawRad, pitchRad: pitchRad).pt
        let lipLeft     = projectHead3D(x: -(6.2 + puff * 1.3), y: 14.2 - chew * 0.7, z: 29.5, yawRad: yawRad, pitchRad: pitchRad).pt
        let lipRight    = projectHead3D(x:  (6.2 + puff * 1.3), y: 14.2 - chew * 0.7, z: 29.5, yawRad: yawRad, pitchRad: pitchRad).pt
        let ctrlLeft    = projectHead3D(x: -(3.2 + puff * 0.7), y: 17.6 - chew * 0.4, z: 29.8, yawRad: yawRad, pitchRad: pitchRad).pt
        let ctrlRight   = projectHead3D(x:  (3.2 + puff * 0.7), y: 17.6 - chew * 0.4, z: 29.8, yawRad: yawRad, pitchRad: pitchRad).pt

        let mouthCenter = projectHead3D(x: 0, y: 15.8 + chew * 1.4, z: 30.0, yawRad: yawRad, pitchRad: pitchRad).pt
        let rx: CGFloat = 2.8 + chew * 2.9 + puff * 0.7
        let ry: CGFloat = 0.8 + chew * 3.5

        ctx.saveGState()

        // Animated open `nom-nom` mouth cavity + tiny pink tongue + crunchy kibble bit!
        if ry > 1.05 {
            let cavity = CGMutablePath()
            cavity.move(to: CGPoint(x: mouthCenter.x - rx, y: mouthCenter.y - ry * 0.35))
            cavity.addQuadCurve(
                to: CGPoint(x: mouthCenter.x + rx, y: mouthCenter.y - ry * 0.35),
                control: CGPoint(x: mouthCenter.x, y: mouthCenter.y - ry * 0.92)
            )
            cavity.addCurve(
                to: CGPoint(x: mouthCenter.x - rx, y: mouthCenter.y - ry * 0.35),
                control1: CGPoint(x: mouthCenter.x + rx * 0.92, y: mouthCenter.y + ry * 1.35),
                control2: CGPoint(x: mouthCenter.x - rx * 0.92, y: mouthCenter.y + ry * 1.35)
            )
            cavity.closeSubpath()

            RGBA.hex(0x882332, 0.96).setFill(in: ctx)
            ctx.addPath(cavity)
            ctx.fillPath()

            ctx.saveGState()
            ctx.addPath(cavity)
            ctx.clip()

            // Tiny sweet pink tongue bobbing inside
            RGBA.hex(0xFF8DA3, 0.95).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(
                x: mouthCenter.x - rx * 0.68,
                y: mouthCenter.y + ry * 0.05,
                width: rx * 1.36,
                height: ry * 1.15
            ))

            // Tiny crunchy golden kibble morsel peeking mid-bite!
            if chew > 0.44 {
                RGBA.hex(0xC68642, 0.95).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(
                    x: mouthCenter.x + 0.4,
                    y: mouthCenter.y - ry * 0.42,
                    width: 2.8,
                    height: 2.2
                ))
            }
            ctx.restoreGState()

            RGBA.hex(0x521C25, 0.78).setStroke(in: ctx)
            ctx.setLineWidth(0.85)
            ctx.addPath(cavity)
            ctx.strokePath()
        }

        // Cute bouncy `ω` upper peanut-cheek smile curves above the chomping jaw
        let lipCol: RGBA = (coat == .classicBlack)
            ? RGBA(0.80, 0.82, 0.85, 0.72)
            : (coat == .tabbyMittens ? RGBA.hex(0x3D3732, 0.84) : RGBA.hex(0x56595F, 0.84))
        lipCol.setStroke(in: ctx)
        ctx.setLineWidth(1.22)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.move(to: philtrumTop)
        ctx.addLine(to: lipCenter)
        ctx.move(to: lipLeft)
        ctx.addQuadCurve(to: lipCenter, control: ctrlLeft)
        ctx.addQuadCurve(to: lipRight, control: ctrlRight)
        ctx.strokePath()

        ctx.restoreGState()
    }

    private static func drawKibblePiece(
        in ctx: CGContext,
        center: CGPoint,
        size: CGFloat,
        rotation: CGFloat,
        kind: Int
    ) {
        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: rotation)

        let outline = RGBA.hex(0x744519, 0.88)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        if kind == 0 {
            // Cute mini golden fish-cracker (小鱼干饼干)!
            let fish = CGMutablePath()
            fish.move(to: CGPoint(x: -size * 1.15, y: 0))
            fish.addQuadCurve(to: CGPoint(x: size * 0.55, y: -size * 0.62), control: CGPoint(x: -size * 0.35, y: -size * 0.88))
            fish.addLine(to: CGPoint(x: size * 1.22, y: -size * 0.68))
            fish.addLine(to: CGPoint(x: size * 0.88, y: 0))
            fish.addLine(to: CGPoint(x: size * 1.22, y: size * 0.68))
            fish.addLine(to: CGPoint(x: size * 0.55, y: size * 0.62))
            fish.addQuadCurve(to: CGPoint(x: -size * 1.15, y: 0), control: CGPoint(x: -size * 0.35, y: size * 0.88))
            fish.closeSubpath()

            RGBA.hex(0xD38E43).setFill(in: ctx)
            ctx.addPath(fish)
            ctx.fillPath()

            outline.setStroke(in: ctx)
            ctx.setLineWidth(0.82)
            ctx.addPath(fish)
            ctx.strokePath()

            RGBA.hex(0xF6C683, 0.72).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -size * 0.55, y: -size * 0.32, width: size * 0.65, height: size * 0.30))
        } else if kind == 1 {
            // Crunchy 4-lobed star/clover kibble pellet
            let star = CGMutablePath()
            for k in 0..<8 {
                let rad = (k % 2 == 0) ? size * 0.96 : size * 0.56
                let ang = CGFloat(k) * (.pi * 0.25)
                let pt = CGPoint(x: cos(ang) * rad, y: sin(ang) * rad)
                if k == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
            }
            star.closeSubpath()

            RGBA.hex(0xC68642).setFill(in: ctx)
            ctx.addPath(star)
            ctx.fillPath()

            outline.setStroke(in: ctx)
            ctx.setLineWidth(0.80)
            ctx.addPath(star)
            ctx.strokePath()

            RGBA.hex(0xE8AF6B, 0.65).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -size * 0.35, y: -size * 0.38, width: size * 0.52, height: size * 0.42))
        } else {
            // Plump roasted round/oval kibble pellet (#A86B2D / #C68642)
            let rect = CGRect(x: -size * 0.92, y: -size * 0.76, width: size * 1.84, height: size * 1.52)
            RGBA.hex(kind % 2 == 0 ? 0xA86B2D : 0xBF7E3A).setFill(in: ctx)
            ctx.fillEllipse(in: rect)

            outline.setStroke(in: ctx)
            ctx.setLineWidth(0.80)
            ctx.strokeEllipse(in: rect)

            RGBA.hex(0xE6AD6C, 0.62).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -size * 0.45, y: -size * 0.42, width: size * 0.68, height: size * 0.40))
        }

        ctx.restoreGState()
    }

    private static func drawSnackMunchBowl(in ctx: CGContext, physics: CatPhysics) {
        let alpha = soloPropAlpha(progress: physics.soloPlayProgress, fadeIn: 0.08, fadeOut: 0.12)
        guard alpha > 0.01 else { return }

        let isOuterLeft = physics.soloSideSign < 0
        let pawPt = physics.rightPaw.point
        let bowlRefX: CGFloat = isOuterLeft ? 146.0 : 222.0
        let dipDirect = max(0, 1.0 - hypot(pawPt.x - bowlRefX, pawPt.y - 236.0) / 22.0)
        let dipScoop = max(0, 1.0 - abs(pawPt.y - 236.0) / 18.0) * 0.75
        let dipProximity = max(dipDirect, dipScoop)
        let jiggleRot = sin(physics.snackMunchPhase * 1.4) * 0.06 * dipProximity
        let popScale = 0.86 + 0.14 * alpha
        let cx: CGFloat = isOuterLeft ? 132.0 : 235.5
        let cy: CGFloat = (isOuterLeft ? 238.5 : 241.5) + dipProximity * 1.1
        let baseTilt: CGFloat = isOuterLeft ? -0.07 : 0.08

        ctx.saveGState()
        ctx.setAlpha(alpha)

        // Soft desk shadow under snack pouch/bowl
        RGBA(0.05, 0.04, 0.06, 0.20).setFill(in: ctx)
        ctx.fillEllipse(in: CGRect(x: cx - 16.5 * popScale, y: cy + 5.2, width: 33.0 * popScale, height: 7.4 * popScale))

        ctx.translateBy(x: cx, y: cy)
        ctx.scaleBy(x: popScale, y: popScale)
        ctx.rotate(by: baseTilt + jiggleRot)

        // Back inner rim of pastel sakura-cream cat-food bowl
        RGBA.hex(0xD98B9E).setFill(in: ctx)
        ctx.fillEllipse(in: CGRect(x: -13.5, y: -6.8, width: 27.0, height: 8.4))

        // Heaped mound of crunchy golden kibble & fish-crackers inside bowl!
        let moundOffsets: [(CGFloat, CGFloat, CGFloat, CGFloat, Int)] = [
            (-7.2, -3.6, 2.8, -0.3, 2),
            (-2.4, -5.2, 3.0,  0.4, 1),
            ( 3.2, -4.8, 3.1, -0.2, 0),
            ( 7.6, -3.2, 2.7,  0.6, 3),
            (-4.6, -1.8, 2.9,  0.2, 0),
            ( 0.8, -2.0, 2.9, -0.5, 2),
            ( 5.4, -1.6, 2.7,  0.1, 1)
        ]
        for (ox, oy, sz, rot, kind) in moundOffsets {
            drawKibblePiece(in: ctx, center: CGPoint(x: ox, y: oy), size: sz, rotation: rot, kind: kind)
        }

        // Cute flared ceramic pastel treat bowl front body
        let bowl = CGMutablePath()
        bowl.move(to: CGPoint(x: -13.8, y: -2.4))
        bowl.addQuadCurve(to: CGPoint(x: 13.8, y: -2.4), control: CGPoint(x: 0, y: 1.6))
        bowl.addLine(to: CGPoint(x: 15.6, y: 7.6))
        bowl.addQuadCurve(to: CGPoint(x: -15.6, y: 7.6), control: CGPoint(x: 0, y: 11.4))
        bowl.closeSubpath()

        RGBA.hex(0xFFE6EE).setFill(in: ctx)
        ctx.addPath(bowl)
        ctx.fillPath()

        // Pastel rose upper lip band
        let rim = CGMutablePath()
        rim.move(to: CGPoint(x: -14.2, y: -2.5))
        rim.addQuadCurve(to: CGPoint(x: 14.2, y: -2.5), control: CGPoint(x: 0, y: 1.5))
        RGBA.hex(0xF4A6B8).setStroke(in: ctx)
        ctx.setLineWidth(2.2)
        ctx.setLineCap(.round)
        ctx.addPath(rim)
        ctx.strokePath()

        RGBA.hex(0xBA7286, 0.82).setStroke(in: ctx)
        ctx.setLineWidth(1.0)
        ctx.addPath(bowl)
        ctx.strokePath()

        // Tiny cute pink fish emblem on front of the bowl
        RGBA.hex(0xF28CA4, 0.90).setFill(in: ctx)
        ctx.fillEllipse(in: CGRect(x: -3.2, y: 2.6, width: 5.2, height: 3.1))
        let tail = CGMutablePath()
        tail.move(to: CGPoint(x: 1.6, y: 4.15))
        tail.addLine(to: CGPoint(x: 4.0, y: 2.5))
        tail.addLine(to: CGPoint(x: 4.0, y: 5.8))
        tail.closeSubpath()
        ctx.addPath(tail)
        ctx.fillPath()

        ctx.restoreGState()
    }

    private static func drawSoloSnackMunch(
        in ctx: CGContext,
        physics: CatPhysics,
        coat: CatCoatTheme,
        headCenter: CGPoint
    ) {
        let alpha = soloPropAlpha(progress: physics.soloPlayProgress, fadeIn: 0.07, fadeOut: 0.12)
        guard alpha > 0.01 else { return }

        ctx.saveGState()
        ctx.setAlpha(alpha)

        // 1. Handful of 5–6 crunchy golden kibble pellets & fish-crackers held right on Milkee's scooping rightPaw!
        let pawPt = physics.rightPaw.point
        let remainingFrac = max(0, min(1, (0.94 - physics.soloPlayProgress) / 0.20))
        if remainingFrac > 0.05 {
            let wobbleX = sin(physics.snackMunchPhase * 1.5) * 0.7
            let wobbleY = cos(physics.snackMunchPhase * 1.5) * 0.6
            // Keep kibble cluster slightly lower-outer on the palm when near mouth so the nom-nom mouth & pink tongue stay visible!
            let nearMouth = max(0, min(1, (182.0 - pawPt.y) / 26.0))
            let holdCenter = CGPoint(
                x: pawPt.x - 1.2 + nearMouth * 3.2 + wobbleX,
                y: pawPt.y - 2.4 + nearMouth * 4.2 + wobbleY
            )

            ctx.saveGState()
            ctx.setAlpha(alpha * min(1.0, remainingFrac * 1.25))

            let kibbleCluster: [(CGFloat, CGFloat, CGFloat, CGFloat, Int)] = [
                (-4.8, -2.6, 3.5, -0.38, 0), // Mini golden fish-cracker
                ( 3.0, -3.8, 3.2,  0.25, 2), // Roasted round kibble
                (-0.6, -5.8, 3.3,  0.52, 1), // Star/clover kibble
                ( 5.2,  0.3, 3.4,  0.44, 0), // Second fish-cracker
                (-5.2,  1.3, 3.0, -0.20, 3), // Plump oval kibble
                ( 0.5,  0.6, 3.2,  0.12, 1)  // Center crunchy star kibble
            ]
            let visibleCount = max(2, Int(ceil(CGFloat(kibbleCluster.count) * remainingFrac)))
            for idx in 0..<visibleCount {
                let item = kibbleCluster[idx]
                drawKibblePiece(
                    in: ctx,
                    center: CGPoint(x: holdCenter.x + item.0, y: holdCenter.y + item.1),
                    size: item.2,
                    rotation: item.3 + sin(physics.snackMunchPhase * 0.5 + CGFloat(idx)) * 0.12,
                    kind: item.4
                )
            }

            // Cute snow-white mitten paw fingers cupping the bottom of the kibble handful!
            let pawCol = pawRGBA(coat)
            let rimCol = (coat == .classicBlack) ? blackOutlineRGBA.withAlpha(0.75) : RGBA.hex(0x888F98, 0.58)
            for (dx, dy, rxT, ryT): (CGFloat, CGFloat, CGFloat, CGFloat) in [
                (-4.2, 3.4, 2.9, 2.3),
                ( 0.0, 4.1, 3.1, 2.4),
                ( 4.2, 3.3, 2.9, 2.3)
            ] {
                let toeRect = CGRect(x: holdCenter.x + dx - rxT, y: holdCenter.y + dy - ryT, width: rxT * 2, height: ryT * 2)
                pawCol.setFill(in: ctx)
                ctx.fillEllipse(in: toeRect)
                rimCol.setStroke(in: ctx)
                ctx.setLineWidth(0.85)
                ctx.strokeEllipse(in: toeRect)
            }

            ctx.restoreGState()
        }

        // 2. 4 tiny golden kibble crumbs bouncing playfully off Milkee's chin/whiskers synchronized with snackMunchPhase!
        if physics.snackCheekPuff > 0.14 {
            let crumbFade = min(1.0, (physics.snackCheekPuff - 0.14) / 0.25)
            let chinOrigin = CGPoint(
                x: headCenter.x + physics.headYaw.value * 4.0,
                y: headCenter.y + 16.2 + physics.headPitch.value * 2.5
            )
            let baseCycle = physics.snackMunchPhase / (.pi * 1.15)
            for i in 0..<4 {
                let rawU = (baseCycle + CGFloat(i) * 0.25).truncatingRemainder(dividingBy: 1.0)
                let u = rawU < 0 ? rawU + 1.0 : rawU
                let cAlpha = sin(u * .pi) * crumbFade
                guard cAlpha > 0.04 else { continue }

                let sign: CGFloat = (i % 2 == 0) ? -1.0 : 1.0
                let spread: CGFloat = (i < 2) ? 1.0 : 0.72
                let cx = chinOrigin.x + sign * (5.5 + u * 22.0 * spread)
                let cy = chinOrigin.y - u * (9.5 * spread) + u * u * 27.0
                let r: CGFloat = (1.9 - u * 0.45) * ((i % 2 == 0) ? 1.05 : 0.90)

                ctx.saveGState()
                ctx.setAlpha(alpha * cAlpha)
                ctx.translateBy(x: cx, y: cy)
                ctx.rotate(by: u * 5.2 * sign + CGFloat(i))

                let cRect = CGRect(x: -r, y: -r * 0.82, width: r * 2.0, height: r * 1.64)
                (i % 2 == 0 ? RGBA.hex(0xC68642) : RGBA.hex(0xE0A25B)).setFill(in: ctx)
                ctx.fillEllipse(in: cRect)
                RGBA.hex(0x744519, 0.80).setStroke(in: ctx)
                ctx.setLineWidth(0.65)
                ctx.strokeEllipse(in: cRect)
                ctx.restoreGState()
            }
        }

        ctx.restoreGState()
    }

    // MARK: - Milkee Exclusive 2: .bellyUpCute (肚皮朝上对着我卖萌)

    private static func drawBellyUpBuddy(
        in ctx: CGContext,
        seatX: CGFloat,
        physics: CatPhysics,
        coat: CatCoatTheme,
        eyeTheme: EyeColorTheme,
        blend: CGFloat,
        isFlipped: Bool = false
    ) {
        let b = max(0, min(1, blend))
        let fadeAlpha: CGFloat = b < 0.25 ? {
            let u = max(0, (b - 0.02) / 0.23)
            return u * u * (3.0 - 2.0 * u)
        }() : 1.0
        guard fadeAlpha > 0.01 else { return }

        let bs = b * b * (3.0 - 2.0 * b)
        let t = physics.time
        let breathScale = 1.0 + sin(t * 2.6) * 0.018
        let happyRock = sin(t * 2.75) * 0.042 * bs
        let rollInTilt = (1.0 - bs) * -0.16
        let popScaleX = (0.92 + 0.08 * bs) * (1.0 + (1.0 - bs) * 0.06)
        let popScaleY = 0.88 + 0.12 * bs

        let center = CGPoint(x: seatX, y: 179.0)
        let isDarkRim = (coat == .classicBlack)
        let isExotic = (coat == .exoticMimi)
        let isNaonao = (coat == .tabbyNaonao)
        let isYige = (coat == .chinchillaYige)
        let isDobby = (coat == .munchkinDobby)
        let isDatou = (coat == .goldenDatou)
        let isTagore = (coat == .ragdollTagore)
        let outerRimCol: RGBA
        switch coat {
        case .siamese:        outerRimCol = siameseOutlineRGBA
        case .exoticMimi:     outerRimCol = RGBA.hex(0x4A3C2F, 0.48)
        case .silverWuhua:    outerRimCol = RGBA.hex(0x9EA4AE, 0.50)
        case .chinchillaYige: outerRimCol = RGBA.hex(0x9099A6, 0.50)
        case .munchkinDobby:  outerRimCol = RGBA.hex(0x524D47, 0.48)
        case .goldenDatou:    outerRimCol = RGBA.hex(0x8D7050, 0.48)
        case .ragdollTagore:  outerRimCol = RGBA.hex(0x463326, 0.52)
        default:              outerRimCol = RGBA.hex(0x838A94, 0.52)
        }

        ctx.saveGState()
        ctx.setAlpha(fadeAlpha)
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: rollInTilt + happyRock)
        ctx.scaleBy(x: popScaleX, y: popScaleY)
        ctx.translateBy(x: -center.x, y: -center.y)

        // 1. Cozy soft shadow beneath Milkee's plush back right behind the keyboard
        RGBA(0.05, 0.05, 0.07, 0.15).setFill(in: ctx)
        ctx.fillEllipse(in: CGRect(x: seatX - 50.0, y: 215.0, width: 100.0, height: 22.0))

        // 2. Happily wagging striped silver tail sweeping out visibly beside the round rump!
        let tailDir: CGFloat = physics.mirrorTail ? -1.0 : 1.0
        let tailWag = sin(t * 6.2) * 14.0
        let tailLift = cos(t * 6.2) * 7.5
        let tRoot = CGPoint(x: seatX + tailDir * 18.0, y: 221.0)
        let tC1   = CGPoint(x: seatX + tailDir * 48.0 + tailWag * 0.25, y: 229.0 + tailLift * 0.3)
        let tC2   = CGPoint(x: seatX + tailDir * 68.0 + tailWag * 0.65, y: 214.0 - tailLift * 0.5)
        let tTip  = CGPoint(x: seatX + tailDir * 75.0 + tailWag * 0.75, y: 194.0 + tailLift)
        let tailW: CGFloat = isYige ? 15.8 : (isTagore ? 14.8 : (isDatou ? 14.2 : (isDobby ? 11.0 : ((coat == .tabbyMittens) ? 9.6 : (isNaonao ? 10.2 : 13.0)))))

        ctx.saveGState()
        if isDarkRim {
            blackOutlineRGBA.setStroke(in: ctx)
            ctx.setLineWidth(tailW + blackOutlineWidth * 2.0)
            ctx.setLineCap(.round)
            ctx.move(to: tRoot)
            ctx.addCurve(to: tTip, control1: tC1, control2: tC2)
            ctx.strokePath()
        }
        (isTagore ? RGBA.hex(0x251B16) : earTailRGBA(coat)).setStroke(in: ctx)
        ctx.setLineWidth(tailW)
        ctx.setLineCap(.round)
        ctx.move(to: tRoot)
        ctx.addCurve(to: tTip, control1: tC1, control2: tC2)
        let tailStrokeBase = ctx.path
        ctx.strokePath()

        if patterned(coat), let line = tailStrokeBase {
            ctx.saveGState()
            ctx.addPath(line.copy(strokingWithWidth: tailW, lineCap: .round, lineJoin: .round, miterLimit: 10))
            ctx.clip()
            let rings: [CGFloat]
            let ringCol: RGBA
            if isYige || isDatou || isTagore {
                rings = []
                ringCol = RGBA.hex(0x000000, 0.0)
            } else if isDobby {
                rings = dobbyTailRings
                ringCol = RGBA.hex(0x45423E, 0.86)
            } else if isExotic {
                rings = exoticMimiTailRings
                ringCol = RGBA.hex(0x1F1A15, 0.90)
            } else if isNaonao {
                rings = naonaoTailRings
                ringCol = RGBA.hex(0x181716, 0.85)
            } else if coat == .tabbyMittens {
                rings = tabbyTailRings
                ringCol = RGBA.hex(0x181716, 0.85)
            } else if coat == .silverWuhua {
                rings = wuhuaTailRings
                ringCol = RGBA.hex(0x888E96, 0.38)
            } else {
                rings = silverShadedTailRings
                ringCol = RGBA.hex(0x6D737B, 0.48)
            }
            if !rings.isEmpty {
                ringCol.setStroke(in: ctx)
                ctx.setLineWidth(isExotic ? 4.3 : 3.6)
                ctx.setLineCap(.butt)
                for rt in rings {
                    let u = 1.0 - rt
                    let p = CGPoint(
                        x: u*u*u*tRoot.x + 3*u*u*rt*tC1.x + 3*u*rt*rt*tC2.x + rt*rt*rt*tTip.x,
                        y: u*u*u*tRoot.y + 3*u*u*rt*tC1.y + 3*u*rt*rt*tC2.y + rt*rt*rt*tTip.y
                    )
                    let dx = 3*u*u*(tC1.x-tRoot.x) + 6*u*rt*(tC2.x-tC1.x) + 3*rt*rt*(tTip.x-tC2.x)
                    let dy = 3*u*u*(tC1.y-tRoot.y) + 6*u*rt*(tC2.y-tC1.y) + 3*rt*rt*(tTip.y-tC2.y)
                    let len = max(0.001, hypot(dx, dy))
                    let nx = -dy / len * 9.0, ny = dx / len * 9.0
                    ctx.move(to: CGPoint(x: p.x + nx, y: p.y + ny))
                    ctx.addLine(to: CGPoint(x: p.x - nx, y: p.y - ny))
                    ctx.strokePath()
                }
            } else if isYige {
                drawRadialGlow(in: ctx, center: tTip, radius: tailW * 1.15, color: RGBA.hex(0x8C94A0, 0.72))
            }
            let tipCol: RGBA
            let tipScale: CGFloat
            if isYige {
                tipCol = RGBA.hex(0x8C94A0, 0.68); tipScale = 0.64
            } else if isDatou {
                tipCol = RGBA.hex(0x1B1714, 0.98); tipScale = 0.66
            } else if isTagore {
                tipCol = RGBA.hex(0x16110F, 0.96); tipScale = 0.65
            } else if isDobby {
                tipCol = RGBA.hex(0x3B3732, 0.90); tipScale = 0.62
            } else if isExotic {
                tipCol = RGBA.hex(0x1F1A15, 0.95); tipScale = 0.62
            } else if coat == .tabbyMittens || isNaonao {
                tipCol = RGBA.hex(0x181716, 0.92); tipScale = 0.62
            } else if coat == .silverWuhua {
                tipCol = RGBA.hex(0x787E87, 0.48); tipScale = 0.62
            } else {
                tipCol = RGBA.hex(0x636870, 0.56); tipScale = 0.62
            }
            tipCol.setFill(in: ctx)
            let capR = tailW * tipScale
            ctx.fillEllipse(in: CGRect(x: tTip.x - capR, y: tTip.y - capR, width: capR * 2, height: capR * 2))
            ctx.restoreGState()
        }
        ctx.restoreGState()

        // 3. Plush outer back/sides cradling a big, round, ultra-fluffy belly!
        let isSlimBelly = (coat == .tabbyMittens)
        let torsoW: CGFloat = (isDatou ? 58.5 : (isYige ? 54.5 : (isTagore ? 54.0 : (isDobby ? 52.0 : (isSlimBelly ? 45.0 : (isNaonao ? 54.0 : 53.5)))))) * breathScale
        let shoulderW: CGFloat = (isDatou ? 49.5 : (isYige ? 46.5 : (isTagore ? 46.0 : (isDobby ? 43.5 : (isSlimBelly ? 38.5 : (isNaonao ? 40.5 : 45.5)))))) * breathScale
        let torsoTopY: CGFloat = 126.0
        let torsoBotY: CGFloat = 230.0

        let cradlePath = CGMutablePath()
        cradlePath.move(to: CGPoint(x: seatX, y: torsoTopY))
        cradlePath.addCurve(
            to: CGPoint(x: seatX + torsoW, y: 182.0),
            control1: CGPoint(x: seatX + shoulderW, y: torsoTopY + 2.0),
            control2: CGPoint(x: seatX + torsoW * 1.04, y: 150.0)
        )
        cradlePath.addCurve(
            to: CGPoint(x: seatX, y: torsoBotY),
            control1: CGPoint(x: seatX + torsoW * 0.98, y: 214.0),
            control2: CGPoint(x: seatX + 30.0, y: torsoBotY)
        )
        cradlePath.addCurve(
            to: CGPoint(x: seatX - torsoW, y: 182.0),
            control1: CGPoint(x: seatX - 30.0, y: torsoBotY),
            control2: CGPoint(x: seatX - torsoW * 0.98, y: 214.0)
        )
        cradlePath.addCurve(
            to: CGPoint(x: seatX, y: torsoTopY),
            control1: CGPoint(x: seatX - torsoW * 1.04, y: 150.0),
            control2: CGPoint(x: seatX - shoulderW, y: torsoTopY + 2.0)
        )
        cradlePath.closeSubpath()

        if isDarkRim {
            blackOutlineRGBA.setStroke(in: ctx)
            ctx.setLineWidth(blackOutlineWidth * 2.0)
            ctx.addPath(cradlePath)
            ctx.strokePath()
        }

        ctx.saveGState()
        ctx.addPath(cradlePath)
        ctx.clip()
        let bellyCradleGrad: CGGradient?
        switch coat {
        case .silverWuhua:    bellyCradleGrad = wuhuaBodyGradient
        case .silverShaded:   bellyCradleGrad = silverShadedBodyGradient
        case .siamese:        bellyCradleGrad = siameseBodyGradient
        case .chinchillaYige: bellyCradleGrad = chinchillaYigeBodyGradient
        case .munchkinDobby:  bellyCradleGrad = munchkinDobbyBodyGradient
        case .goldenDatou:    bellyCradleGrad = goldenDatouBodyGradient
        case .ragdollTagore:  bellyCradleGrad = ragdollTagoreBodyGradient
        default:              bellyCradleGrad = nil
        }
        if let grad = bellyCradleGrad {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: seatX, y: torsoTopY),
                end: CGPoint(x: seatX, y: torsoBotY),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        } else {
            bodyRGBA(coat).setFill(in: ctx)
            ctx.fill(CGRect(x: seatX - 65, y: torsoTopY - 6, width: 130, height: 120))
        }
        if isTagore {
            // Roasted walnut/seal-brown shoulders & outer flanks on Ragdoll Tagore!
            RGBA.hex(0x6B523F, 0.88).setFill(in: ctx)
            ctx.fill(CGRect(x: seatX - 65, y: torsoTopY - 6, width: 130, height: 120))
        }

        // Diffused silver-tipped / pewter outer flank shading along left & right sides
        if coat == .silverShaded || coat == .silverWuhua || isYige || isDobby {
            (isDobby ? RGBA.hex(0x524D47, 0.58) : RGBA.hex(0x8D929B, 0.28)).setStroke(in: ctx)
            ctx.setLineWidth(isDobby ? 4.0 : 5.0)
            ctx.setLineCap(.round)
            for sign: CGFloat in [-1, 1] {
                for ry: CGFloat in [162.0, 182.0, 200.0] {
                    ctx.move(to: CGPoint(x: seatX + sign * (torsoW + 2.0), y: ry))
                    ctx.addQuadCurve(
                        to: CGPoint(x: seatX + sign * (torsoW - 12.0), y: ry + 3.0),
                        control: CGPoint(x: seatX + sign * (torsoW - 5.0), y: ry - 1.5)
                    )
                }
            }
            ctx.strokePath()
        }

        // Big, round, ultra-fluffy belly in the center!
        let bellyRx: CGFloat = (isDatou ? 43.5 : (isYige ? 40.5 : (isSlimBelly ? 33.0 : (isNaonao ? 40.0 : 39.5)))) * breathScale
        let bellyRy: CGFloat = 42.0 * breathScale
        let bellyCY: CGFloat = 181.5
        if coat != .classicBlack {
            // Soft outer Transition Halo
            let haloCol: RGBA = isNaonao
                ? RGBA.hex(0xD89A58, 0.58)
                : (isExotic ? RGBA.hex(0xC9B499, 0.55) : (isDatou ? RGBA.hex(0xE7BF8E, 0.55) : (isYige ? RGBA.hex(0xDCE1E7, 0.78) : RGBA.hex(0xF3F2EE, 0.72))))
            haloCol.setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(
                x: seatX - bellyRx * 1.07,
                y: bellyCY - bellyRy * 1.05,
                width: bellyRx * 2.14,
                height: bellyRy * 2.10
            ))
            let bellyFill: RGBA = isYige
                ? RGBA.hex(0xF2F5F8, 0.98)
                : (isDatou ? RGBA.hex(0xFBF8F1, 0.98) : (isExotic ? RGBA.hex(0xEFE8DC, 0.92) : RGBA.hex(0xFAF9F6, 0.98)))
            bellyFill.setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(
                x: seatX - bellyRx,
                y: bellyCY - bellyRy,
                width: bellyRx * 2.0,
                height: bellyRy * 2.0
            ))

            // Subtle soft grey fur tufts along upper chest & fluffy outer belly rim (keeps center mochi tummy pure & round!)
            RGBA.hex(0xAEB4BE, 0.42).setStroke(in: ctx)
            ctx.setLineWidth(1.30)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            // Upper chest fluff W-tuft
            ctx.move(to: CGPoint(x: seatX - 7.0, y: 150.5))
            ctx.addQuadCurve(to: CGPoint(x: seatX - 1.2, y: 154.5), control: CGPoint(x: seatX - 4.0, y: 154.2))
            ctx.addQuadCurve(to: CGPoint(x: seatX + 1.8, y: 151.2), control: CGPoint(x: seatX + 0.4, y: 152.6))
            ctx.addQuadCurve(to: CGPoint(x: seatX + 7.0, y: 150.5), control: CGPoint(x: seatX + 4.5, y: 154.2))
            // Soft outer-rim fur tufts where snow-white belly meets silver sides
            for sign: CGFloat in [-1, 1] {
                ctx.move(to: CGPoint(x: seatX + sign * (bellyRx - 1.5), y: 173.0))
                ctx.addQuadCurve(
                    to: CGPoint(x: seatX + sign * (bellyRx + 4.0), y: 178.5),
                    control: CGPoint(x: seatX + sign * (bellyRx + 3.2), y: 174.5)
                )
                ctx.move(to: CGPoint(x: seatX + sign * (bellyRx - 3.5), y: 188.0))
                ctx.addQuadCurve(
                    to: CGPoint(x: seatX + sign * (bellyRx + 2.5), y: 193.5),
                    control: CGPoint(x: seatX + sign * (bellyRx + 1.8), y: 189.5)
                )
            }
            ctx.strokePath()
        }
        ctx.restoreGState()

        if !isDarkRim {
            outerRimCol.setStroke(in: ctx)
            ctx.setLineWidth(1.12)
            ctx.addPath(cradlePath)
            ctx.strokePath()
        }

        // 4. Pillowy tilted head resting cozily near the top shoulders, ears splayed out wide & relaxed!
        let bellyHeadY: CGFloat = isDatou ? 116.2 : (isYige ? 116.8 : (isTagore ? 117.5 : 118.5))
        let headCenter = CGPoint(x: seatX - 1.5 + sin(t * 2.75) * 1.8, y: bellyHeadY)
        let headRoll: CGFloat = 0.105 + sin(t * 2.75) * 0.035
        let earTwitch = physics.earTwitch.value * 0.04

        ctx.saveGState()
        ctx.translateBy(x: headCenter.x, y: headCenter.y)
        ctx.rotate(by: headRoll)

        // Wide-splayed relaxed ears (fold ~ 0.68 so ears splay out cutely like a cat lying on its back!)
        drawEar3D(in: ctx, isLeft: true, yawRad: 0, pitchRad: -0.06, fold: 0.68, twitch: earTwitch, coat: coat, outlineOnly: isDarkRim)
        drawEar3D(in: ctx, isLeft: false, yawRad: 0, pitchRad: -0.06, fold: 0.68, twitch: -earTwitch, coat: coat, outlineOnly: isDarkRim)
        if isDarkRim {
            drawEar3D(in: ctx, isLeft: true, yawRad: 0, pitchRad: -0.06, fold: 0.68, twitch: earTwitch, coat: coat, outlineOnly: false)
            drawEar3D(in: ctx, isLeft: false, yawRad: 0, pitchRad: -0.06, fold: 0.68, twitch: -earTwitch, coat: coat, outlineOnly: false)
        }

        // Coat-accurate head resting on the fluffy chest ruff
        let hW: CGFloat = isDatou ? 51.5 : (isYige ? 49.0 : (isTagore ? 47.5 : (isDobby ? 44.5 : (isSlimBelly ? 42.0 : (isNaonao ? 40.5 : 48.0)))))
        let hTop: CGFloat = -30.5
        let hBot: CGFloat = 26.5
        let headPath = CGMutablePath()
        headPath.move(to: CGPoint(x: 0, y: hTop))
        headPath.addCurve(
            to: CGPoint(x: hW, y: 6.5),
            control1: CGPoint(x: 31.0, y: hTop),
            control2: CGPoint(x: hW + 1.5, y: -13.5)
        )
        headPath.addCurve(
            to: CGPoint(x: 0, y: hBot),
            control1: CGPoint(x: hW - 1.5, y: 20.5),
            control2: CGPoint(x: 24.0, y: hBot)
        )
        headPath.addCurve(
            to: CGPoint(x: -hW, y: 6.5),
            control1: CGPoint(x: -24.0, y: hBot),
            control2: CGPoint(x: -hW + 1.5, y: 20.5)
        )
        headPath.addCurve(
            to: CGPoint(x: 0, y: hTop),
            control1: CGPoint(x: -hW - 1.5, y: -13.5),
            control2: CGPoint(x: -31.0, y: hTop)
        )
        headPath.closeSubpath()

        if isDarkRim {
            blackOutlineRGBA.setStroke(in: ctx)
            ctx.setLineWidth(blackOutlineWidth * 2.0)
            ctx.addPath(headPath)
            ctx.strokePath()
        }

        ctx.saveGState()
        ctx.addPath(headPath)
        ctx.clip()
        if (coat == .silverShaded || coat == .silverWuhua),
           let grad = (coat == .silverWuhua ? wuhuaBodyGradient : silverShadedBodyGradient) {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: 0, y: hTop - 2.0),
                end: CGPoint(x: 0, y: hBot + 4.0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            // Plush snow-cream lower cheeks, peanut whisker pads & chin
            RGBA.hex(0xFAF9F6, 0.96).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -44.0, y: 1.5, width: 88.0, height: 30.0))

            // Milkee's signature soft misty silver forehead brow wisps
            RGBA.hex(0x6F7378, 0.44).setStroke(in: ctx)
            ctx.setLineWidth(3.0)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: 0, y: -28.0))
            ctx.addLine(to: CGPoint(x: 0, y: -11.0))
            ctx.strokePath()

            RGBA.hex(0x7D8187, 0.28).setStroke(in: ctx)
            ctx.setLineWidth(2.3)
            for sign: CGFloat in [-1, 1] {
                ctx.move(to: CGPoint(x: sign * 10.2, y: -27.0))
                ctx.addLine(to: CGPoint(x: sign * 8.2, y: -14.5))
                ctx.move(to: CGPoint(x: sign * 19.0, y: -24.0))
                ctx.addLine(to: CGPoint(x: sign * 16.2, y: -14.0))
            }
            ctx.strokePath()
        } else if isYige, let grad = chinchillaYigeBodyGradient {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: 0, y: hTop - 2.0),
                end: CGPoint(x: 0, y: hBot + 4.0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            // Cool frosted silver lower cheeks & smoky nasal bridge (ZERO warm champagne blush!)
            RGBA.hex(0xEEF1F5, 0.94).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -44.0, y: 1.5, width: 88.0, height: 30.0))
            RGBA.hex(0xA6AEBA, 0.56).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -5.8, y: -6.5, width: 11.6, height: 13.5))
            RGBA.hex(0xE2E6EB, 0.90).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -16.0, y: 5.5, width: 15.0, height: 9.5))
            ctx.fillEllipse(in: CGRect(x: 1.0, y: 5.5, width: 15.0, height: 9.5))
        } else if isDobby, let grad = munchkinDobbyBodyGradient {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: 0, y: hTop - 2.0),
                end: CGPoint(x: 0, y: hBot + 4.0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            // Ivory spectacles + sandy nose bridge + 5-stroke forehead M + snow-white chin/muzzle!
            RGBA.hex(0xF0EEE8, 0.84).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -27.0, y: -11.5, width: 20.0, height: 17.5))
            ctx.fillEllipse(in: CGRect(x: 7.0, y: -11.5, width: 20.0, height: 17.5))
            RGBA.hex(0xCBB9A1, 0.64).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -5.5, y: -9.5, width: 11.0, height: 17.5))
            RGBA.hex(0xF7F6F2, 0.98).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -21.0, y: 6.0, width: 42.0, height: 22.0))
            RGBA.hex(0x45423E, 0.86).setStroke(in: ctx)
            ctx.setLineWidth(2.3)
            ctx.setLineCap(.round)
            for dx: CGFloat in [-14.5, -7.2, 0.0, 7.2, 14.5] {
                ctx.move(to: CGPoint(x: dx, y: -28.0))
                ctx.addLine(to: CGPoint(x: dx * 0.78, y: -12.5))
            }
            ctx.strokePath()
        } else if isDatou, let grad = goldenDatouBodyGradient {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: 0, y: hTop - 2.0),
                end: CGPoint(x: 0, y: hBot + 4.0),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            // Vanilla-cream lower cheeks & chonky double chin + soft golden-tipped crown
            RGBA.hex(0xFBF8F1, 0.95).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -46.0, y: 2.0, width: 92.0, height: 30.0))
            RGBA.hex(0x8D7050, 0.24).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -26.0, y: hTop, width: 52.0, height: 15.0))
        } else if isTagore {
            // Oat-cream crown rim + velvety charcoal-seal mask + white brow wisp + pure snow-white chin!
            RGBA.hex(0xC8B9A6).setFill(in: ctx)
            ctx.fill(CGRect(x: -55, y: -38, width: 110, height: 72))
            RGBA.hex(0x7D6552, 0.92).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -40.5, y: -22.0, width: 81.0, height: 46.0))
            RGBA.hex(0x3A2A22, 0.94).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -33.5, y: -18.5, width: 67.0, height: 37.5))
            RGBA.hex(0x181514, 0.95).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -26.5, y: -14.5, width: 53.0, height: 28.5))
            // Signature vertical white brow wisp
            RGBA.hex(0xFAF9F6, 0.96).setStroke(in: ctx)
            ctx.setLineWidth(2.0)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: 0, y: -15.5))
            ctx.addLine(to: CGPoint(x: 0, y: -7.2))
            ctx.strokePath()
            // Pure snow-white chin joining into chest ruff
            RGBA.hex(0xFAF9F6, 0.98).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -14.5, y: 12.5, width: 29.0, height: 16.0))
        } else {
            bodyRGBA(coat).setFill(in: ctx)
            ctx.fill(CGRect(x: -55, y: -38, width: 110, height: 72))
        }
        ctx.restoreGState()

        // Upper crown & cheek contour stroke (leaving bottom chin open so head melts into fluffy white neck ruff!)
        if !isDarkRim {
            let crownArc = CGMutablePath()
            crownArc.move(to: CGPoint(x: -42.5, y: 16.5))
            crownArc.addCurve(
                to: CGPoint(x: -hW, y: 6.5),
                control1: CGPoint(x: -45.5, y: 13.5),
                control2: CGPoint(x: -hW + 0.5, y: 10.5)
            )
            crownArc.addCurve(
                to: CGPoint(x: 0, y: hTop),
                control1: CGPoint(x: -hW - 1.5, y: -13.5),
                control2: CGPoint(x: -31.0, y: hTop)
            )
            crownArc.addCurve(
                to: CGPoint(x: hW, y: 6.5),
                control1: CGPoint(x: 31.0, y: hTop),
                control2: CGPoint(x: hW + 1.5, y: -13.5)
            )
            crownArc.addCurve(
                to: CGPoint(x: 42.5, y: 16.5),
                control1: CGPoint(x: hW - 0.5, y: 10.5),
                control2: CGPoint(x: 45.5, y: 13.5)
            )
            outerRimCol.setStroke(in: ctx)
            ctx.setLineWidth(1.08)
            ctx.setLineCap(.round)
            ctx.addPath(crownArc)
            ctx.strokePath()
        }

        // Warm pink cheek blushes (#FF9EB5 alpha 0.42) — omitted on cool silver Yige & dark-masked Tagore!
        if !isYige && !isTagore {
            for sign: CGFloat in [-1, 1] {
                let bx = sign * 27.5
                let by: CGFloat = 8.4
                drawRadialGlow(in: ctx, center: CGPoint(x: bx, y: by), radius: 11.5, color: RGBA.hex(0xFF9EB5, 0.24))
                RGBA.hex(0xFF9EB5, 0.42).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: bx - 7.8, y: by - 4.3, width: 15.6, height: 8.6))
            }
        }

        // Huge round glossy boba eyes (or Mimi's compact Exotic / Yige's emerald / Tagore's sapphire eyes) blinking sweetly at the user!
        let closure = max(0, min(1, physics.effectiveEyeClosure))
        let gaze = physics.eyeGaze.point
        for isLeft in [true, false] {
            let sign: CGFloat = isLeft ? -1.0 : 1.0
            ctx.saveGState()
            ctx.translateBy(x: sign * (isExotic ? 19.0 : (isDatou ? 19.2 : (isYige ? 18.6 : 17.6))), y: -1.8)

            if physics.isHappyClosedEyes || closure >= 0.82 {
                // Sweet curved happy/blinking eyelids (visible warm taupe #85786E over Tagore's dark charcoal-seal mask!)
                let bHalfW: CGFloat = isExotic ? 8.6 : 11.2
                let bLidCol: RGBA = isTagore
                    ? RGBA.hex(0x85786E, 0.96)
                    : (coat == .classicBlack ? eyePrimaryRGBA(eyeTheme) : RGBA.hex(0x2F2D2B, 0.92))
                bLidCol.setStroke(in: ctx)
                ctx.setLineWidth(isExotic ? 2.15 : 2.4)
                ctx.setLineCap(.round)
                ctx.move(to: CGPoint(x: -bHalfW, y: 1.2))
                ctx.addQuadCurve(to: CGPoint(x: bHalfW, y: 1.2), control: CGPoint(x: 0, y: physics.isHappyClosedEyes ? (isExotic ? -4.2 : -5.2) : (isExotic ? 4.6 : 5.6)))
                ctx.strokePath()
            } else {
                let rx: CGFloat = isExotic ? 9.4 : 12.8
                let ry: CGFloat = isExotic ? 8.8 : 12.3
                let eyeRect = CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)

                // Crisp dark British / Persian kohl / Exotic eyeliner rim
                if coat != .classicBlack {
                    ctx.saveGState()
                    if closure > 0 {
                        ctx.clip(to: CGRect(x: -rx - 3, y: -ry - 2 + (2 * ry + 4) * closure,
                                            width: 2 * rx + 6, height: (2 * ry + 4) * (1 - closure)))
                    }
                    (isYige ? RGBA.hex(0x141617, 0.96) : RGBA.hex(0x1C1D1A, 0.92)).setFill(in: ctx)
                    ctx.fillEllipse(in: eyeRect.insetBy(dx: isYige ? -1.65 : (isExotic ? -1.3 : -1.5), dy: isYige ? -1.55 : (isExotic ? -1.2 : -1.4)))
                    ctx.restoreGState()
                }

                ctx.saveGState()
                ctx.addEllipse(in: eyeRect)
                ctx.clip()
                if closure > 0 {
                    ctx.clip(to: CGRect(x: -rx - 2, y: -ry + 2 * ry * closure,
                                        width: 2 * rx + 4, height: 2 * ry * (1 - closure)))
                }

                if let irisSprite = cachedIrisSprite(for: eyeTheme) {
                    ctx.saveGState()
                    ctx.translateBy(x: -rx, y: ry)
                    ctx.scaleBy(x: 1.0, y: -1.0)
                    ctx.draw(irisSprite, in: CGRect(x: 0, y: 0, width: rx * 2.0, height: ry * 2.0))
                    ctx.restoreGState()
                } else {
                    eyePrimaryRGBA(eyeTheme).setFill(in: ctx)
                    ctx.fill(eyeRect)
                }

                // Pupil (slender vertical emerald pupil on Yige; round glossy boba pupil on others!)
                let px = gaze.x * (isExotic ? 1.5 : 2.0)
                let py = gaze.y * (isExotic ? 1.35 : 1.8)
                let pupilRect: CGRect
                if isYige {
                    pupilRect = CGRect(x: px - 3.3, y: py - 7.1, width: 6.6, height: 14.2)
                } else {
                    let bobaR: CGFloat = isExotic ? 6.2 : 8.9
                    pupilRect = CGRect(x: px - bobaR, y: py - bobaR, width: bobaR * 2.0, height: bobaR * 2.0)
                }
                if eyeTheme == .emeraldSilver {
                    RGBA.hex(0x6D6A49, 0.50).setFill(in: ctx)
                    ctx.fillEllipse(in: pupilRect.insetBy(dx: -1.2, dy: -1.2))
                }
                catBlackRGBA.setFill(in: ctx)
                ctx.fillEllipse(in: pupilRect)

                // Glossy catchlights!
                let gScale: CGFloat = isExotic ? 0.68 : 1.0
                ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.96)
                ctx.fillEllipse(in: CGRect(x: px - 5.2 * gScale, y: py - 5.8 * gScale, width: 4.8 * gScale, height: 4.6 * gScale))
                ctx.setFillColor(red: 1.0, green: 0.98, blue: 0.99, alpha: 0.72)
                ctx.fillEllipse(in: CGRect(x: px + 2.2 * gScale, y: py + 2.0 * gScale, width: 2.5 * gScale, height: 2.5 * gScale))
                ctx.restoreGState()
            }
            ctx.restoreGState()
        }

        // Coat-accurate nose + sweet smile!
        if isNaonao {
            RGBA.hex(0xF7B2BE, 0.38).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -7.2, y: 5.0, width: 14.4, height: 8.8))
        }
        let nHalfW: CGFloat = isNaonao ? 4.2 : (isYige ? 3.2 : 2.8)
        let nTopY: CGFloat = isYige ? 5.2 : (isNaonao ? 7.0 : 7.4)
        let nBotY: CGFloat = isYige ? 8.2 : (isNaonao ? 11.4 : 10.6)
        let nosePath = CGMutablePath()
        nosePath.move(to: CGPoint(x: -nHalfW, y: nTopY))
        nosePath.addQuadCurve(to: CGPoint(x: nHalfW, y: nTopY), control: CGPoint(x: 0, y: nTopY - (isNaonao ? 1.1 : 0.7)))
        nosePath.addQuadCurve(to: CGPoint(x: 0, y: nBotY), control: CGPoint(x: nHalfW * 0.78, y: nBotY - 1.0))
        nosePath.addQuadCurve(to: CGPoint(x: -nHalfW, y: nTopY), control: CGPoint(x: -nHalfW * 0.78, y: nBotY - 1.0))
        nosePath.closeSubpath()
        let bellyNoseCol: RGBA
        switch coat {
        case .classicBlack:   bellyNoseCol = RGBA(0.18, 0.13, 0.13, 0.95)
        case .ragdollTagore:  bellyNoseCol = RGBA.hex(0x161515)
        case .exoticMimi:     bellyNoseCol = RGBA.hex(0x7A493A)
        case .tabbyNaonao:    bellyNoseCol = RGBA.hex(0xF598A6)
        case .chinchillaYige: bellyNoseCol = RGBA.hex(0xD47E7A)
        case .munchkinDobby:  bellyNoseCol = RGBA.hex(0xD98A82)
        case .goldenDatou:    bellyNoseCol = RGBA.hex(0xE9939B)
        default:              bellyNoseCol = RGBA.hex(0xCE7272)
        }
        bellyNoseCol.setFill(in: ctx)
        ctx.addPath(nosePath)
        ctx.fillPath()
        if coat != .classicBlack {
            let rimColN: RGBA = isNaonao
                ? RGBA.hex(0xC46E7B, 0.88)
                : (isYige ? RGBA.hex(0x1D1F21, 0.94) : (isDobby ? RGBA.hex(0x221F1E, 0.90) : (isTagore ? RGBA.hex(0x0D0C0C, 0.90) : RGBA.hex(0x36393E, 0.85))))
            rimColN.setStroke(in: ctx)
            ctx.setLineWidth(isYige ? 1.15 : 0.95)
            ctx.addPath(nosePath)
            ctx.strokePath()
        }
        if isDatou {
            // Datou's tiny dark beauty mole on upper-left edge of his sakura-pink nose (x = -1.6, y = 7.6)!
            RGBA.hex(0x4A3931, 0.94).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -2.65, y: 6.55, width: 2.1, height: 2.1))
        } else if isTagore {
            // Wet glossy sheen on Tagore's jet-black nose
            RGBA.hex(0x3E3D3F, 0.88).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -1.8, y: nTopY + 0.4, width: 3.4, height: 1.2))
        }

        // Tiny rosy happy mouth peek under the `:3` center cleft
        let smilePeek = CGMutablePath()
        smilePeek.move(to: CGPoint(x: -2.5, y: 13.6))
        smilePeek.addQuadCurve(to: CGPoint(x: 2.5, y: 13.6), control: CGPoint(x: 0, y: 16.8))
        smilePeek.closeSubpath()
        RGBA.hex(0xF08297, 0.90).setFill(in: ctx)
        ctx.addPath(smilePeek)
        ctx.fillPath()

        // Upturned sweet `:3` (`ω`) smile curves
        (coat == .classicBlack ? RGBA(0.82, 0.84, 0.86, 0.72) : RGBA.hex(0x52555B, 0.84)).setStroke(in: ctx)
        ctx.setLineWidth(1.25)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.move(to: CGPoint(x: 0, y: 10.6))
        ctx.addLine(to: CGPoint(x: 0, y: 12.8))
        ctx.move(to: CGPoint(x: -6.8, y: 12.6))
        ctx.addQuadCurve(to: CGPoint(x: 0, y: 12.8), control: CGPoint(x: -3.4, y: 16.2))
        ctx.addQuadCurve(to: CGPoint(x: 6.8, y: 12.6), control: CGPoint(x: 3.4, y: 16.2))
        ctx.strokePath()

        // Soft cheek whiskers
        let whiskerCol: RGBA = (coat == .classicBlack || coat == .tabbyMittens || isNaonao || isExotic || isTagore || isYige || isDobby || isDatou)
            ? RGBA.hex(isTagore ? 0xFFFFFF : 0xF5F7F7, isTagore ? 0.94 : 0.85)
            : RGBA.hex(0x787E86, 0.56)
        whiskerCol.setStroke(in: ctx)
        ctx.setLineWidth(1.0)
        for sign: CGFloat in [-1, 1] {
            for (y0, xEnd, yEnd): (CGFloat, CGFloat, CGFloat) in [
                (9.2, 41.5, 6.8),
                (12.6, 43.0, 12.4),
                (16.0, 40.5, 17.8)
            ] {
                ctx.move(to: CGPoint(x: sign * 25.0, y: y0))
                ctx.addQuadCurve(
                    to: CGPoint(x: sign * xEnd, y: yEnd),
                    control: CGPoint(x: sign * ((25.0 + xEnd) * 0.5), y: (y0 + yEnd) * 0.5 - 0.8)
                )
            }
        }
        ctx.strokePath()

        // Wearable Hat while belly-up!
        if physics.assignedHat != .none {
            drawHatGraphic(
                in: ctx,
                hat: physics.assignedHat,
                coat: coat,
                yawRad: 0,
                pitchRad: -0.05,
                centerOffset: .zero,
                bounceY: 0,
                scale: 0.96
            )
        }
        ctx.restoreGState() // End tilted head space

        // Wearable Neck Accessory while belly-up (tucked snugly under chin between bunny paws!)
        if physics.assignedAccessory != .none {
            drawAccessoryGraphic(
                in: ctx,
                accessory: physics.assignedAccessory,
                center: CGPoint(x: headCenter.x, y: headCenter.y + 26.5),
                neckHalfW: isSlimBelly ? 33.5 : (isNaonao ? 35.0 : 38.5),
                tilt: headRoll * 0.65,
                sway: sin(t * 2.75) * 0.06,
                jiggleY: 0,
                tailScaleY: 0.82,
                isFlipped: isFlipped
            )
        }

        // Optional 2.5D Music Headphones if system music is playing while belly-up!
        if physics.musicHeadphoneIntensity.value > 0.02 {
            ctx.saveGState()
            ctx.translateBy(x: headCenter.x, y: headCenter.y)
            ctx.rotate(by: headRoll - physics.headTilt.value)
            ctx.translateBy(x: -headCenter.x, y: -headCenter.y)
            drawHeadphones(in: ctx, center: headCenter, physics: physics, eyeTheme: eyeTheme, coat: coat)
            ctx.restoreGState()
        }

        // 5. All 4 mitten/coat paws curled up in the air with cute coat-accurate toe-beans,
        //    gently paddling/wiggling out of phase (sin(physics.time * 6.5))!
        let pawFill: RGBA = (coat == .classicBlack)
            ? catBlackRGBA
            : ((isExotic || isDatou || isYige || isDobby || isTagore) ? pawRGBA(coat) : RGBA.hex(0xFAF9F6))
        let pawRim: RGBA = isDarkRim
            ? blackOutlineRGBA
            : (isExotic ? RGBA.hex(0x3B3026, 0.55) : (isDatou ? RGBA.hex(0x8D7050, 0.58) : (isTagore ? RGBA.hex(0xA89C92, 0.58) : RGBA.hex(0x838A94, 0.58))))
        let beanPink: RGBA
        let beanShade: RGBA
        if isDobby {
            beanPink = RGBA.hex(0x2B211C, 0.95)
            beanShade = RGBA.hex(0x19120F, 0.65)
        } else if isDatou {
            beanPink = RGBA.hex(0x2D231D, 0.94)
            beanShade = RGBA.hex(0x1B1410, 0.62)
        } else if isYige {
            // Dusty-rose paw pads (#C67E86) framed with dark outline (#303336)!
            beanPink = RGBA.hex(0xC67E86, 0.96)
            beanShade = RGBA.hex(0x303336, 0.92)
        } else if isTagore {
            beanPink = RGBA.hex(0xF0A3B0, 0.96)
            beanShade = RGBA.hex(0xD48292, 0.58)
        } else if isExotic {
            beanPink = RGBA.hex(0x2B231D, 0.90)
            beanShade = RGBA.hex(0x1D1713, 0.55)
        } else {
            beanPink = RGBA.hex(0xF4A6B8, 0.95)
            beanShade = RGBA.hex(0xDE8398, 0.55)
        }
        let padPhase = t * 6.5

        // 5a. Front "bunny paws / 兔兔手" folded adorably inward on left & right of upper chest
        let frontShoulderX: CGFloat = isDatou ? 45.0 : (isDobby ? 37.5 : 42.0)
        let frontWristX: CGFloat = isDobby ? 27.0 : (isDatou ? 31.0 : 28.5)
        for isLeft in [true, false] {
            let sign: CGFloat = isLeft ? -1.0 : 1.0
            let wave = sin(padPhase + (isLeft ? 0.0 : .pi))
            let shoulderPt = CGPoint(x: seatX + sign * frontShoulderX, y: 152.0)
            let wristPt = CGPoint(x: seatX + sign * frontWristX, y: (isDobby ? 156.5 : 155.5) + wave * (isDobby ? 3.2 : 4.4))

            ctx.saveGState()
            // Short plush foreleg curving inward from shoulder
            limbRGBA(coat).setStroke(in: ctx)
            ctx.setLineWidth(isDatou ? 17.5 : (isYige ? 16.5 : 15.5))
            ctx.setLineCap(.round)
            ctx.move(to: shoulderPt)
            ctx.addQuadCurve(
                to: wristPt,
                control: CGPoint(x: seatX + sign * (frontShoulderX - 3.0), y: 147.5 + wave * 2.0)
            )
            ctx.strokePath()

            // Curled bunny mitten paw showing coat-accurate toe-beans!
            ctx.translateBy(x: wristPt.x, y: wristPt.y)
            ctx.rotate(by: sign * (-0.28 + wave * 0.13))

            let mittenRect = CGRect(x: -9.6, y: -7.8, width: 19.2, height: 16.4)
            pawFill.setFill(in: ctx)
            ctx.fillEllipse(in: mittenRect)
            pawRim.setStroke(in: ctx)
            ctx.setLineWidth(isDarkRim ? 1.5 : 1.05)
            ctx.strokeEllipse(in: mittenRect)

            // Palm pad + 3 plump toe-beans (with crisp #303336 dark outline on Yige's dusty-rose pads!)
            beanShade.setFill(in: ctx)
            ctx.fillEllipse(in: isYige ? CGRect(x: -3.7, y: -1.2, width: 7.4, height: 5.5) : CGRect(x: -3.3, y: -0.4, width: 6.6, height: 4.8))
            if isYige {
                for (bx, by): (CGFloat, CGFloat) in [(-4.4, -3.6), (0.0, -4.6), (4.4, -3.6)] {
                    ctx.fillEllipse(in: CGRect(x: bx - 2.05, y: by - 1.95, width: 4.1, height: 3.9))
                }
            }
            beanPink.setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -3.0, y: -0.6, width: 6.0, height: 4.3))
            for (bx, by): (CGFloat, CGFloat) in [(-4.4, -3.6), (0.0, -4.6), (4.4, -3.6)] {
                ctx.fillEllipse(in: CGRect(x: bx - 1.55, y: by - 1.45, width: 3.1, height: 2.9))
            }
            ctx.restoreGState()
        }

        // 5b. Cute upturned hind bean-paws (后jiojio 肉垫) wiggling happily on left & right of lower belly!
        for isLeft in [true, false] {
            let sign: CGFloat = isLeft ? -1.0 : 1.0
            let kick = sin(padPhase + (isLeft ? 1.35 : 4.49))
            let haunchPt = CGPoint(x: seatX + sign * (isDatou ? 42.0 : 38.5), y: 214.0)
            let footPt = CGPoint(x: seatX + sign * (isDatou ? 39.0 : (isDobby ? 33.5 : 35.5)), y: 207.0 + kick * (isDobby ? 3.0 : 4.0))

            ctx.saveGState()
            // Plush chubby drumstick haunch cushion
            limbRGBA(coat).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: haunchPt.x - 12.5, y: haunchPt.y - 9.5, width: 25.0, height: 19.0))

            ctx.translateBy(x: footPt.x, y: footPt.y)
            ctx.rotate(by: sign * (0.26 + kick * 0.11))

            let footRect = CGRect(x: -9.8, y: -12.0, width: 19.6, height: 24.0)
            pawFill.setFill(in: ctx)
            ctx.fillEllipse(in: footRect)
            pawRim.setStroke(in: ctx)
            ctx.setLineWidth(isDarkRim ? 1.5 : 1.10)
            ctx.strokeEllipse(in: footRect)

            // Plump central pad + 4 oval toe beans (with crisp #303336 dark outline on Yige!)
            beanShade.setFill(in: ctx)
            ctx.fillEllipse(in: isYige ? CGRect(x: -4.4, y: -0.1, width: 8.8, height: 6.8) : CGRect(x: -4.1, y: 0.8, width: 8.2, height: 6.0))
            if isYige {
                for (bx, by, rotB): (CGFloat, CGFloat, CGFloat) in [
                    (-5.0, -3.4, -0.28),
                    (-1.7, -5.8, -0.08),
                    ( 1.7, -5.8,  0.08),
                    ( 5.0, -3.4,  0.28)
                ] {
                    ctx.saveGState()
                    ctx.translateBy(x: bx, y: by)
                    ctx.rotate(by: rotB)
                    ctx.fillEllipse(in: CGRect(x: -2.15, y: -2.55, width: 4.3, height: 5.1))
                    ctx.restoreGState()
                }
            }
            beanPink.setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -3.7, y: 0.6, width: 7.4, height: 5.4))
            for (bx, by, rotB): (CGFloat, CGFloat, CGFloat) in [
                (-5.0, -3.4, -0.28),
                (-1.7, -5.8, -0.08),
                ( 1.7, -5.8,  0.08),
                ( 5.0, -3.4,  0.28)
            ] {
                ctx.saveGState()
                ctx.translateBy(x: bx, y: by)
                ctx.rotate(by: rotB)
                ctx.fillEllipse(in: CGRect(x: -1.65, y: -2.05, width: 3.3, height: 4.1))
                ctx.restoreGState()
            }
            ctx.restoreGState()
        }

        ctx.restoreGState() // End body roll/scale transform

        // 6. Floating pastel-pink hearts rising gently above Belly-Up Milkee's head & ears!
        let heartConfigs: [(dx: CGFloat, baseY: CGFloat, rise: CGFloat, phaseOff: CGFloat, scale: CGFloat)] = [
            (-30.0, 78.0, 38.0, 0.00, 0.88),
            ( 28.0, 76.0, 40.0, 0.34, 0.96),
            ( -2.0, 70.0, 36.0, 0.67, 0.78)
        ]
        for hc in heartConfigs {
            let rawP = (t * 0.62 + hc.phaseOff).truncatingRemainder(dividingBy: 1.0)
            let p = rawP < 0 ? rawP + 1.0 : rawP
            let hAlpha = sin(p * .pi) * fadeAlpha * bs * 0.92
            guard hAlpha > 0.03 else { continue }

            let hx = seatX + hc.dx + sin(p * .pi * 2.2 + hc.phaseOff * 6.0) * 5.5
            let hy = hc.baseY - p * hc.rise
            let hScale = hc.scale * (0.72 + 0.32 * sin(min(1.0, p * 2.2) * .pi * 0.5))
            let hSway = sin(p * .pi * 2.0 + hc.phaseOff * 4.0) * 0.15

            ctx.saveGState()
            ctx.setAlpha(hAlpha)
            ctx.translateBy(x: hx, y: hy)
            ctx.rotate(by: hSway)
            ctx.scaleBy(x: hScale, y: hScale)

            let heart = CGMutablePath()
            heart.move(to: CGPoint(x: 0, y: 5.4))
            heart.addCurve(to: CGPoint(x: -6.6, y: -1.6), control1: CGPoint(x: -3.6, y: 3.0), control2: CGPoint(x: -6.8, y: 0.9))
            heart.addCurve(to: CGPoint(x: 0, y: -3.2), control1: CGPoint(x: -6.6, y: -5.1), control2: CGPoint(x: -2.1, y: -5.6))
            heart.addCurve(to: CGPoint(x: 6.6, y: -1.6), control1: CGPoint(x: 2.1, y: -5.6), control2: CGPoint(x: 6.6, y: -5.1))
            heart.addCurve(to: CGPoint(x: 0, y: 5.4), control1: CGPoint(x: 6.8, y: 0.9), control2: CGPoint(x: 3.6, y: 3.0))
            heart.closeSubpath()

            RGBA.hex(0xFF6B98).setFill(in: ctx)
            ctx.addPath(heart)
            ctx.fillPath()

            RGBA.hex(0xFFDCE6, 0.85).setStroke(in: ctx)
            ctx.setLineWidth(0.9)
            ctx.addPath(heart)
            ctx.strokePath()

            RGBA.white.withAlpha(0.84).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -3.9, y: -3.2, width: 2.1, height: 1.5))
            ctx.restoreGState()
        }
    }

    // MARK: - Wearable Wardrobe: 5 Hats (`drawHat`) & 6 Scarves/Collars (`drawNeckAccessory`)

    private static func drawHat(
        in ctx: CGContext,
        center: CGPoint,
        physics: CatPhysics,
        coat: CatCoatTheme
    ) {
        let hat = physics.assignedHat
        guard hat != .none else { return }

        let yawRad = physics.headYaw.value * 0.50
        let pitchRad = physics.headPitch.value * 0.16
        let jiggleAmp = min(1.0, physics.accessoryJigglePhase / 1.4)
        let jiggle = physics.accessoryJigglePhase > 0.001 ? sin(physics.accessoryJigglePhase) * jiggleAmp : 0.0
        let bounceY = (1.0 - physics.bodySquash.value) * -2.2 + jiggle * 1.2

        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: physics.headTilt.value)
        drawHatGraphic(
            in: ctx,
            hat: hat,
            coat: coat,
            yawRad: yawRad,
            pitchRad: pitchRad,
            centerOffset: .zero,
            bounceY: bounceY,
            scale: 1.0
        )
        ctx.restoreGState()
    }

    private static func drawHatGraphic(
        in ctx: CGContext,
        hat: CatHat,
        coat: CatCoatTheme,
        yawRad: CGFloat,
        pitchRad: CGFloat,
        centerOffset: CGPoint,
        bounceY: CGFloat,
        scale: CGFloat
    ) {
        guard hat != .none else { return }
        let isExotic = (coat == .exoticMimi)
        let isChubby = (coat == .silverShaded)
        let isWuhua = (coat == .silverWuhua)
        let isNaonao = (coat == .tabbyNaonao)
        let isSlim = (coat == .tabbyMittens)
        let isSiamese = (coat == .siamese)
        let isYige = (coat == .chinchillaYige)
        let isDobby = (coat == .munchkinDobby)
        let isDatou = (coat == .goldenDatou)
        let isTagore = (coat == .ragdollTagore)

        let crownBaseY: CGFloat = isDatou ? -31.2 : (isExotic ? -27.5 : (isYige ? -28.0 : (isDobby ? -28.8 : (isTagore ? -29.6 : (isNaonao ? -28.0 : (isChubby ? -30.5 : (isWuhua ? -30.2 : (isSiamese ? -29.5 : -30.0))))))))
        let hatWidthScale: CGFloat = isDatou ? 1.15 : (isExotic ? 1.11 : (isYige ? 1.10 : (isChubby ? 1.07 : (isTagore ? 1.06 : (isWuhua ? 1.03 : (isDobby ? 1.01 : (isNaonao ? 0.88 : (isSlim ? 0.91 : (isSiamese ? 0.95 : 1.00)))))))))
        let crownAnchor = projectHead3D(x: 0, y: crownBaseY - 0.6, z: 2.5, yawRad: yawRad, pitchRad: pitchRad).pt

        ctx.saveGState()
        ctx.translateBy(x: centerOffset.x + crownAnchor.x, y: centerOffset.y + crownAnchor.y + bounceY)
        ctx.rotate(by: yawRad * 0.12)
        if scale != 1.0 {
            ctx.scaleBy(x: scale, y: scale)
        }
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        switch hat {
        case .none:
            break

        case .tangerine:
            // 1. 大吉小橘子: Plump auspicious mandarin orange perched cozily on the crown + green stem & leaf!
            RGBA(0.10, 0.06, 0.03, 0.22).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -11.5, y: -0.6, width: 23.0, height: 5.2))

            let rx: CGFloat = 11.4
            let ry: CGFloat = 8.9
            let bodyRect = CGRect(x: -rx, y: -ry * 2.0 + 2.2, width: rx * 2.0, height: ry * 2.0)
            let midY = bodyRect.midY

            ctx.saveGState()
            ctx.addEllipse(in: bodyRect)
            ctx.clip()
            if let grad = tangerineGradient {
                ctx.drawRadialGradient(
                    grad,
                    startCenter: CGPoint(x: -3.8, y: midY - 3.2),
                    startRadius: 0.6,
                    endCenter: CGPoint(x: 1.5, y: midY + 1.5),
                    endRadius: rx * 1.22,
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
            } else {
                RGBA.hex(0xFF922B).setFill(in: ctx)
                ctx.fill(bodyRect)
            }
            // Subtle warm citrus segment & peel dimple accents
            RGBA.hex(0xFFF3BF, 0.56).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -6.8, y: midY - 5.4, width: 5.2, height: 2.8))
            RGBA.hex(0xC94408, 0.36).setFill(in: ctx)
            for (dx, dy): (CGFloat, CGFloat) in [(4.2, 1.4), (6.8, -1.2), (2.2, 3.8), (-3.5, 3.6)] {
                ctx.fillEllipse(in: CGRect(x: dx - 0.65, y: midY + dy - 0.65, width: 1.3, height: 1.3))
            }
            ctx.restoreGState()

            RGBA.hex(0xA83805, 0.86).setStroke(in: ctx)
            ctx.setLineWidth(1.1)
            ctx.strokeEllipse(in: bodyRect)

            // Top dimple calyx + short woody-green stem + jaunty fresh emerald leaf!
            let topY = bodyRect.minY + 1.6
            RGBA.hex(0x3B6E22).setStroke(in: ctx)
            ctx.setLineWidth(1.8)
            ctx.move(to: CGPoint(x: 0, y: topY + 0.8))
            ctx.addQuadCurve(to: CGPoint(x: 1.2, y: topY - 4.2), control: CGPoint(x: 0.2, y: topY - 2.0))
            ctx.strokePath()

            let leaf = CGMutablePath()
            leaf.move(to: CGPoint(x: 0.8, y: topY - 2.6))
            leaf.addQuadCurve(to: CGPoint(x: 10.6, y: topY - 5.2), control: CGPoint(x: 5.2, y: topY - 8.0))
            leaf.addQuadCurve(to: CGPoint(x: 0.8, y: topY - 2.6), control: CGPoint(x: 6.4, y: topY - 0.4))
            leaf.closeSubpath()
            RGBA.hex(0x52B788).setFill(in: ctx)
            ctx.addPath(leaf)
            ctx.fillPath()
            RGBA.hex(0x2D6A4F, 0.88).setStroke(in: ctx)
            ctx.setLineWidth(0.95)
            ctx.addPath(leaf)
            ctx.strokePath()
            ctx.move(to: CGPoint(x: 1.5, y: topY - 2.8))
            ctx.addLine(to: CGPoint(x: 8.6, y: topY - 4.6))
            ctx.strokePath()

        case .frogBeanie:
            // 2. 青蛙毛线帽: Cozy knitted sage-meadow green beanie + 2 cute big froggy eyes on top!
            let halfW: CGFloat = 24.5 * hatWidthScale
            let rimY: CGFloat = 11.2
            let domeTopY: CGFloat = -9.5

            let dome = CGMutablePath()
            dome.move(to: CGPoint(x: -halfW, y: rimY))
            dome.addCurve(
                to: CGPoint(x: 0, y: domeTopY),
                control1: CGPoint(x: -halfW * 1.02, y: -3.5),
                control2: CGPoint(x: -halfW * 0.56, y: domeTopY)
            )
            dome.addCurve(
                to: CGPoint(x: halfW, y: rimY),
                control1: CGPoint(x: halfW * 0.56, y: domeTopY),
                control2: CGPoint(x: halfW * 1.02, y: -3.5)
            )
            dome.addQuadCurve(to: CGPoint(x: -halfW, y: rimY), control: CGPoint(x: 0, y: rimY - 3.2))
            dome.closeSubpath()

            RGBA.hex(0x74B859).setFill(in: ctx)
            ctx.addPath(dome)
            ctx.fillPath()

            // Soft yarn stitch lines inside dome
            ctx.saveGState()
            ctx.addPath(dome)
            ctx.clip()
            RGBA.hex(0x94D178, 0.48).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -halfW * 0.65, y: domeTopY + 1.5, width: halfW * 1.3, height: 8.5))
            RGBA.hex(0x528E3B, 0.42).setStroke(in: ctx)
            ctx.setLineWidth(1.1)
            for frac: CGFloat in [-0.62, -0.30, 0.0, 0.30, 0.62] {
                ctx.move(to: CGPoint(x: halfW * frac * 0.72, y: domeTopY + 1.0))
                ctx.addQuadCurve(to: CGPoint(x: halfW * frac, y: rimY), control: CGPoint(x: halfW * frac * 0.94, y: 1.5))
            }
            ctx.strokePath()
            ctx.restoreGState()

            RGBA.hex(0x467D31, 0.88).setStroke(in: ctx)
            ctx.setLineWidth(1.15)
            ctx.addPath(dome)
            ctx.strokePath()

            // Cozy ribbed green cuff band along brow
            let cuff = CGMutablePath()
            cuff.move(to: CGPoint(x: -(halfW + 1.4), y: rimY + 0.6))
            cuff.addQuadCurve(to: CGPoint(x: halfW + 1.4, y: rimY + 0.6), control: CGPoint(x: 0, y: rimY - 3.8))
            cuff.addQuadCurve(to: CGPoint(x: halfW + 0.8, y: rimY - 4.2), control: CGPoint(x: halfW + 2.2, y: rimY - 1.8))
            cuff.addQuadCurve(to: CGPoint(x: -(halfW + 0.8), y: rimY - 4.2), control: CGPoint(x: 0, y: rimY - 8.2))
            cuff.addQuadCurve(to: CGPoint(x: -(halfW + 1.4), y: rimY + 0.6), control: CGPoint(x: -(halfW + 2.2), y: rimY - 1.8))
            cuff.closeSubpath()

            RGBA.hex(0x63A649).setFill(in: ctx)
            ctx.addPath(cuff)
            ctx.fillPath()
            RGBA.hex(0x41752D, 0.88).setStroke(in: ctx)
            ctx.setLineWidth(1.05)
            ctx.addPath(cuff)
            ctx.strokePath()

            for step in -4...4 {
                let rxTick = CGFloat(step) * (halfW * 0.21)
                let baseCurveY = rimY - 1.8 - (1.0 - pow(CGFloat(step) / 4.5, 2)) * 2.0
                ctx.move(to: CGPoint(x: rxTick, y: baseCurveY - 1.8))
                ctx.addLine(to: CGPoint(x: rxTick, y: baseCurveY + 1.9))
            }
            ctx.strokePath()

            // Two cute big froggy eyes on top + tiny frog blush & stitched smile!
            for sign: CGFloat in [-1, 1] {
                let fx = sign * (12.8 * hatWidthScale)
                let fy = domeTopY + 1.8
                let socketR: CGFloat = 7.2
                RGBA.hex(0x74B859).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: fx - socketR, y: fy - socketR, width: socketR * 2, height: socketR * 2))
                RGBA.hex(0x41752D, 0.90).setStroke(in: ctx)
                ctx.setLineWidth(1.15)
                ctx.strokeEllipse(in: CGRect(x: fx - socketR, y: fy - socketR, width: socketR * 2, height: socketR * 2))

                let whiteR: CGFloat = 5.4
                RGBA.hex(0xFCFBF7).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: fx - whiteR, y: fy - whiteR + 0.4, width: whiteR * 2, height: whiteR * 2))

                let pupR: CGFloat = 3.3
                RGBA.hex(0x1B1F1A).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: fx - pupR - sign * 0.4, y: fy - pupR + 0.4, width: pupR * 2, height: pupR * 2))

                RGBA.white.setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: fx - 2.2, y: fy - 2.3, width: 2.1, height: 2.1))

                // Tiny rosy frog cheek blush on dome
                RGBA.hex(0xFF9EB5, 0.65).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: sign * 9.5 - 3.1, y: 0.4, width: 6.2, height: 3.4))
            }
            // Sweet stitched frog smile between frog cheeks
            RGBA.hex(0x356124, 0.85).setStroke(in: ctx)
            ctx.setLineWidth(1.2)
            ctx.move(to: CGPoint(x: -4.2, y: 0.8))
            ctx.addQuadCurve(to: CGPoint(x: 4.2, y: 0.8), control: CGPoint(x: 0, y: 3.6))
            ctx.strokePath()

        case .pomBeanie:
            // 3. 毛球绒线帽: Warm winter cranberry-berry ribbed beanie + oatmeal cuff + fluffy round pom-pom!
            let halfW: CGFloat = 24.0 * hatWidthScale
            let rimY: CGFloat = 11.4
            let domeTopY: CGFloat = -10.8

            let dome = CGMutablePath()
            dome.move(to: CGPoint(x: -halfW, y: rimY - 2.0))
            dome.addCurve(
                to: CGPoint(x: 0, y: domeTopY),
                control1: CGPoint(x: -halfW * 0.98, y: -4.2),
                control2: CGPoint(x: -halfW * 0.50, y: domeTopY)
            )
            dome.addCurve(
                to: CGPoint(x: halfW, y: rimY - 2.0),
                control1: CGPoint(x: halfW * 0.50, y: domeTopY),
                control2: CGPoint(x: halfW * 0.98, y: -4.2)
            )
            dome.closeSubpath()

            RGBA.hex(0xC93B4B).setFill(in: ctx)
            ctx.addPath(dome)
            ctx.fillPath()

            ctx.saveGState()
            ctx.addPath(dome)
            ctx.clip()
            RGBA.hex(0xE66473, 0.42).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -halfW * 0.55, y: domeTopY + 1.5, width: halfW * 1.1, height: 8.0))
            // Crisp cable-knit vertical ribs + subtle cream fair-isle snow dots!
            RGBA.hex(0x96212F, 0.55).setStroke(in: ctx)
            ctx.setLineWidth(1.25)
            for frac: CGFloat in [-0.66, -0.33, 0.0, 0.33, 0.66] {
                ctx.move(to: CGPoint(x: halfW * frac * 0.45, y: domeTopY + 0.5))
                ctx.addQuadCurve(to: CGPoint(x: halfW * frac, y: rimY), control: CGPoint(x: halfW * frac * 0.88, y: -1.0))
            }
            ctx.strokePath()
            RGBA.hex(0xFAF5EB, 0.72).setFill(in: ctx)
            for dx: CGFloat in [-10.0, -3.4, 3.4, 10.0] {
                ctx.fillEllipse(in: CGRect(x: dx - 1.1, y: 0.2, width: 2.2, height: 2.2))
            }
            ctx.restoreGState()

            RGBA.hex(0x8A1C29, 0.88).setStroke(in: ctx)
            ctx.setLineWidth(1.15)
            ctx.addPath(dome)
            ctx.strokePath()

            // Thick plush turned-up cream ribbed cuff
            let cuff = CGMutablePath()
            cuff.move(to: CGPoint(x: -(halfW + 1.8), y: rimY + 1.0))
            cuff.addQuadCurve(to: CGPoint(x: halfW + 1.8, y: rimY + 1.0), control: CGPoint(x: 0, y: rimY - 3.5))
            cuff.addQuadCurve(to: CGPoint(x: halfW + 1.0, y: rimY - 4.8), control: CGPoint(x: halfW + 2.8, y: rimY - 2.0))
            cuff.addQuadCurve(to: CGPoint(x: -(halfW + 1.0), y: rimY - 4.8), control: CGPoint(x: 0, y: rimY - 9.0))
            cuff.addQuadCurve(to: CGPoint(x: -(halfW + 1.8), y: rimY + 1.0), control: CGPoint(x: -(halfW + 2.8), y: rimY - 2.0))
            cuff.closeSubpath()

            RGBA.hex(0xF7F2E7).setFill(in: ctx)
            ctx.addPath(cuff)
            ctx.fillPath()
            RGBA.hex(0xC2B6A1, 0.90).setStroke(in: ctx)
            ctx.setLineWidth(1.05)
            ctx.addPath(cuff)
            ctx.strokePath()

            for step in -5...5 {
                let rxTick = CGFloat(step) * (halfW * 0.18)
                let cyTick = rimY - 2.0 - (1.0 - pow(CGFloat(step) / 5.5, 2)) * 2.2
                ctx.move(to: CGPoint(x: rxTick, y: cyTick - 2.1))
                ctx.addLine(to: CGPoint(x: rxTick, y: cyTick + 2.1))
            }
            ctx.strokePath()

            // Fluffy cloud-scalloped round cream pom-pom on top!
            let pomCenter = CGPoint(x: 0, y: domeTopY - 4.8 + bounceY * 0.25)
            let pomR: CGFloat = 6.8
            let pom = CGMutablePath()
            let lobes = 10
            for k in 0..<lobes {
                let a0 = CGFloat(k) * (.pi * 2.0 / CGFloat(lobes))
                let a1 = CGFloat(k + 1) * (.pi * 2.0 / CGFloat(lobes))
                let aMid = (a0 + a1) * 0.5
                let p0 = CGPoint(x: pomCenter.x + cos(a0) * (pomR * 0.84), y: pomCenter.y + sin(a0) * (pomR * 0.84))
                let p1 = CGPoint(x: pomCenter.x + cos(a1) * (pomR * 0.84), y: pomCenter.y + sin(a1) * (pomR * 0.84))
                let ctrl = CGPoint(x: pomCenter.x + cos(aMid) * (pomR * 1.18), y: pomCenter.y + sin(aMid) * (pomR * 1.18))
                if k == 0 { pom.move(to: p0) }
                pom.addQuadCurve(to: p1, control: ctrl)
            }
            pom.closeSubpath()
            RGBA.hex(0xFAF6EE).setFill(in: ctx)
            ctx.addPath(pom)
            ctx.fillPath()
            RGBA.hex(0xC9BEAA, 0.88).setStroke(in: ctx)
            ctx.setLineWidth(1.0)
            ctx.addPath(pom)
            ctx.strokePath()

        case .miniCrown:
            // 4. 迷你小皇冠: Gleaming gold royal crown with ruby & emerald jewels nestled between the ears!
            let baseW: CGFloat = 13.5
            let topW: CGFloat = 15.2
            let baseY: CGFloat = 2.4
            let peakY: CGFloat = -12.6

            RGBA(0.12, 0.08, 0.02, 0.22).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -baseW - 1.0, y: baseY - 1.2, width: (baseW + 1.0) * 2.0, height: 4.5))

            let crown = CGMutablePath()
            crown.move(to: CGPoint(x: -baseW, y: baseY))
            crown.addLine(to: CGPoint(x: -topW, y: peakY + 2.4))
            crown.addQuadCurve(to: CGPoint(x: -6.5, y: -4.2), control: CGPoint(x: -10.2, y: -3.2))
            crown.addLine(to: CGPoint(x: 0, y: peakY - 1.4))
            crown.addQuadCurve(to: CGPoint(x: 6.5, y: -4.2), control: CGPoint(x: 3.5, y: -3.5))
            crown.addLine(to: CGPoint(x: topW, y: peakY + 2.4))
            crown.addLine(to: CGPoint(x: baseW, y: baseY))
            crown.addQuadCurve(to: CGPoint(x: -baseW, y: baseY), control: CGPoint(x: 0, y: baseY + 2.4))
            crown.closeSubpath()

            ctx.saveGState()
            ctx.addPath(crown)
            ctx.clip()
            if let grad = crownGoldGradient {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: -topW, y: peakY),
                    end: CGPoint(x: topW, y: baseY + 2.0),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
            } else {
                RGBA.hex(0xFFD43B).setFill(in: ctx)
                ctx.fill(CGRect(x: -20, y: -18, width: 40, height: 24))
            }
            ctx.restoreGState()

            RGBA.hex(0x8C5E08, 0.92).setStroke(in: ctx)
            ctx.setLineWidth(1.15)
            ctx.addPath(crown)
            ctx.strokePath()

            // Raised royal base band rim
            ctx.move(to: CGPoint(x: -baseW + 0.6, y: baseY - 3.4))
            ctx.addQuadCurve(to: CGPoint(x: baseW - 0.6, y: baseY - 3.4), control: CGPoint(x: 0, y: baseY - 1.4))
            ctx.strokePath()

            // Golden pearl tips atop the 3 peaks
            for (px, py): (CGFloat, CGFloat) in [(-topW, peakY + 2.0), (0, peakY - 1.8), (topW, peakY + 2.0)] {
                let pr: CGFloat = (px == 0) ? 2.2 : 1.9
                RGBA.hex(0xFFE885).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: px - pr, y: py - pr, width: pr * 2, height: pr * 2))
                RGBA.hex(0x8C5E08, 0.90).setStroke(in: ctx)
                ctx.setLineWidth(0.9)
                ctx.strokeEllipse(in: CGRect(x: px - pr, y: py - pr, width: pr * 2, height: pr * 2))
                RGBA.white.withAlpha(0.90).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: px - 0.9, y: py - 1.0, width: 1.0, height: 1.0))
            }

            // Center crimson ruby + flanking emerald gems!
            let rubyRect = CGRect(x: -2.2, y: -3.2, width: 4.4, height: 4.8)
            RGBA.hex(0xE03131).setFill(in: ctx)
            ctx.fillEllipse(in: rubyRect)
            RGBA.hex(0x7A1212, 0.85).setStroke(in: ctx)
            ctx.setLineWidth(0.8)
            ctx.strokeEllipse(in: rubyRect)
            RGBA.hex(0xFFA8A8, 0.90).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -1.1, y: -2.4, width: 1.4, height: 1.3))

            for sign: CGFloat in [-1, 1] {
                let gemRect = CGRect(x: sign * 7.8 - 1.6, y: -2.2, width: 3.2, height: 3.4)
                RGBA.hex(0x2F9E44).setFill(in: ctx)
                ctx.fillEllipse(in: gemRect)
                RGBA.hex(0x185925, 0.85).setStroke(in: ctx)
                ctx.strokeEllipse(in: gemRect)
                RGBA.hex(0xB2F2BB, 0.90).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: sign * 7.8 - 0.8, y: -1.6, width: 1.1, height: 1.0))
            }

        case .strawHat:
            // 5. 红丝带草帽: Sunny woven golden straw boater hat + crisp vermilion-red ribbon band & bow!
            let brimRx: CGFloat = 29.5 * hatWidthScale
            let brimRy: CGFloat = 7.4
            let brimCenterY: CGFloat = 4.6
            let domeW: CGFloat = 17.5 * hatWidthScale
            let domeTopY: CGFloat = -9.8

            // Soft brim shadow on crown fur
            RGBA(0.10, 0.07, 0.03, 0.20).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -brimRx * 0.92, y: brimCenterY - brimRy + 2.2, width: brimRx * 1.84, height: brimRy * 2.0))

            // Wide sunny woven straw brim
            let brimRect = CGRect(x: -brimRx, y: brimCenterY - brimRy, width: brimRx * 2.0, height: brimRy * 2.0)
            ctx.saveGState()
            ctx.addEllipse(in: brimRect)
            ctx.clip()
            if let grad = strawHatGradient {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: 0, y: brimRect.minY),
                    end: CGPoint(x: 0, y: brimRect.maxY),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
            } else {
                RGBA.hex(0xE6C16A).setFill(in: ctx)
                ctx.fill(brimRect)
            }
            // Subtle concentric woven straw rings on brim
            RGBA.hex(0xB88B32, 0.42).setStroke(in: ctx)
            ctx.setLineWidth(0.85)
            ctx.strokeEllipse(in: brimRect.insetBy(dx: 3.8, dy: 1.5))
            ctx.restoreGState()

            RGBA.hex(0x966D1F, 0.88).setStroke(in: ctx)
            ctx.setLineWidth(1.1)
            ctx.strokeEllipse(in: brimRect)

            // Rounded-flat boater straw dome
            let dome = CGMutablePath()
            dome.move(to: CGPoint(x: -domeW, y: brimCenterY - 0.5))
            dome.addQuadCurve(to: CGPoint(x: -domeW * 0.86, y: domeTopY + 1.6), control: CGPoint(x: -domeW * 1.02, y: -4.0))
            dome.addQuadCurve(to: CGPoint(x: domeW * 0.86, y: domeTopY + 1.6), control: CGPoint(x: 0, y: domeTopY - 2.2))
            dome.addQuadCurve(to: CGPoint(x: domeW, y: brimCenterY - 0.5), control: CGPoint(x: domeW * 1.02, y: -4.0))
            dome.addQuadCurve(to: CGPoint(x: -domeW, y: brimCenterY - 0.5), control: CGPoint(x: 0, y: brimCenterY + 3.4))
            dome.closeSubpath()

            ctx.saveGState()
            ctx.addPath(dome)
            ctx.clip()
            if let grad = strawHatGradient {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: -domeW, y: domeTopY),
                    end: CGPoint(x: domeW, y: brimCenterY + 2.0),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
            } else {
                RGBA.hex(0xF0CE7A).setFill(in: ctx)
                ctx.fill(CGRect(x: -domeW - 2, y: domeTopY - 3, width: (domeW + 2) * 2, height: 22))
            }
            // Braided straw horizontal & diagonal texture ticks
            RGBA.hex(0xB88B32, 0.40).setStroke(in: ctx)
            ctx.setLineWidth(0.85)
            for sy: CGFloat in [domeTopY + 3.8, domeTopY + 7.2] {
                ctx.move(to: CGPoint(x: -domeW, y: sy))
                ctx.addQuadCurve(to: CGPoint(x: domeW, y: sy), control: CGPoint(x: 0, y: sy + 1.8))
            }
            ctx.strokePath()

            // Crisp vermilion-red satin ribbon band wrapping base of dome!
            let ribbon = CGMutablePath()
            ribbon.move(to: CGPoint(x: -domeW - 1.0, y: brimCenterY - 4.4))
            ribbon.addQuadCurve(to: CGPoint(x: domeW + 1.0, y: brimCenterY - 4.4), control: CGPoint(x: 0, y: brimCenterY - 1.2))
            ribbon.addLine(to: CGPoint(x: domeW + 1.0, y: brimCenterY + 1.8))
            ribbon.addQuadCurve(to: CGPoint(x: -domeW - 1.0, y: brimCenterY + 1.8), control: CGPoint(x: 0, y: brimCenterY + 4.4))
            ribbon.closeSubpath()
            RGBA.hex(0xD62828).setFill(in: ctx)
            ctx.addPath(ribbon)
            ctx.fillPath()
            RGBA.hex(0x8F1414, 0.85).setStroke(in: ctx)
            ctx.setLineWidth(0.9)
            ctx.addPath(ribbon)
            ctx.strokePath()
            ctx.restoreGState()

            RGBA.hex(0x966D1F, 0.88).setStroke(in: ctx)
            ctx.setLineWidth(1.1)
            ctx.addPath(dome)
            ctx.strokePath()

            // Cute side red ribbon bow & fluttering tails on viewer-right!
            let bowX = domeW * 0.72
            let bowY = brimCenterY - 0.6
            RGBA.hex(0xC92020).setFill(in: ctx)
            RGBA.hex(0x851010, 0.88).setStroke(in: ctx)
            ctx.setLineWidth(0.85)
            for (tx, ty): (CGFloat, CGFloat) in [(3.5, 6.2), (7.6, 5.0)] {
                let tail = CGMutablePath()
                tail.move(to: CGPoint(x: bowX, y: bowY))
                tail.addLine(to: CGPoint(x: bowX + tx, y: bowY + ty))
                tail.addLine(to: CGPoint(x: bowX + tx + 2.4, y: bowY + ty - 1.4))
                tail.closeSubpath()
                ctx.addPath(tail)
                ctx.drawPath(using: .fillStroke)
            }
            for sgn: CGFloat in [-1, 1] {
                ctx.fillEllipse(in: CGRect(x: bowX + sgn * 3.0 - 2.8, y: bowY - 2.1, width: 5.6, height: 4.2))
                ctx.strokeEllipse(in: CGRect(x: bowX + sgn * 3.0 - 2.8, y: bowY - 2.1, width: 5.6, height: 4.2))
            }
            RGBA.hex(0xEB3B3B).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: bowX - 1.8, y: bowY - 1.8, width: 3.6, height: 3.6))

        case .santaHat:
            // 6. 圣诞红帽: Plush drooping crimson-velvet Santa cap + scalloped cloud-white shearling brim + bouncy pom-pom!
            let halfW: CGFloat = 24.8 * hatWidthScale
            let rimY: CGFloat = 10.8
            let pomBounce: CGFloat = bounceY * 0.55
            let tipPt = CGPoint(x: halfW * 1.24, y: -3.6 + pomBounce)

            // Soft drop shadow cast onto crown fur
            RGBA(0.08, 0.03, 0.03, 0.22).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -(halfW + 1.5), y: rimY - 2.6, width: (halfW + 1.5) * 2.0, height: 6.4))

            // Plush drooping crimson-velvet cap curving jauntily to viewer-right
            let cap = CGMutablePath()
            cap.move(to: CGPoint(x: -halfW * 0.92, y: rimY - 2.6))
            cap.addCurve(
                to: CGPoint(x: -1.5, y: -21.8),
                control1: CGPoint(x: -halfW * 1.04, y: -8.6),
                control2: CGPoint(x: -halfW * 0.56, y: -22.2)
            )
            cap.addCurve(
                to: tipPt,
                control1: CGPoint(x: halfW * 0.68, y: -21.4),
                control2: CGPoint(x: halfW * 1.26, y: -13.6 + pomBounce * 0.5)
            )
            cap.addCurve(
                to: CGPoint(x: halfW * 0.88, y: rimY - 2.8),
                control1: CGPoint(x: halfW * 0.96, y: -2.4 + pomBounce * 0.35),
                control2: CGPoint(x: halfW * 0.94, y: 3.4)
            )
            cap.addQuadCurve(
                to: CGPoint(x: -halfW * 0.92, y: rimY - 2.6),
                control: CGPoint(x: 0, y: rimY - 6.8)
            )
            cap.closeSubpath()

            ctx.saveGState()
            ctx.addPath(cap)
            ctx.clip()
            if let grad = santaVelvetGradient {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: -halfW * 0.45, y: -22.0),
                    end: CGPoint(x: halfW * 0.85, y: rimY),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
            } else {
                RGBA.hex(0xC9242E).setFill(in: ctx)
                ctx.fill(cap.boundingBoxOfPath)
            }
            // Soft velvet upper-left sheen & natural drooping fold crease
            RGBA.hex(0xF56E76, 0.34).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -halfW * 0.68, y: -18.8, width: halfW * 0.95, height: 10.5))

            RGBA.hex(0x6E0D14, 0.34).setStroke(in: ctx)
            ctx.setLineWidth(2.4)
            ctx.move(to: CGPoint(x: halfW * 0.20, y: -8.8))
            ctx.addQuadCurve(
                to: CGPoint(x: halfW * 0.86, y: 1.4),
                control: CGPoint(x: halfW * 0.58, y: -5.8)
            )
            ctx.strokePath()
            ctx.restoreGState()

            RGBA.hex(0x730E16, 0.90).setStroke(in: ctx)
            ctx.setLineWidth(1.15)
            ctx.addPath(cap)
            ctx.strokePath()

            // Fluffy scalloped cloud-white shearling brim (#FAF8F3 + soft taupe shading #D9D2C5) hugging crown
            let brimCount = 9
            let brimSpan = halfW + 1.8
            var brimCenters: [(pt: CGPoint, r: CGFloat)] = []
            brimCenters.reserveCapacity(brimCount)
            for i in 0..<brimCount {
                let u = CGFloat(i) / CGFloat(brimCount - 1)
                let bx = -brimSpan + u * (brimSpan * 2.0)
                let arch = 1.0 - pow((u - 0.5) * 2.0, 2)
                let by = rimY - 1.2 - arch * 4.4
                let r: CGFloat = 4.6 + arch * 1.15
                brimCenters.append((CGPoint(x: bx, y: by), r))
            }

            // Soft taupe underside rim shadow
            RGBA.hex(0xD9D2C5).setFill(in: ctx)
            for puff in brimCenters {
                ctx.fillEllipse(in: CGRect(x: puff.pt.x - puff.r, y: puff.pt.y - puff.r + 1.2, width: puff.r * 2.0, height: puff.r * 2.0))
            }
            // Delicate outer contour around shearling puffs
            RGBA.hex(0xB5ACA0, 0.85).setStroke(in: ctx)
            ctx.setLineWidth(1.0)
            for puff in brimCenters {
                ctx.strokeEllipse(in: CGRect(x: puff.pt.x - puff.r, y: puff.pt.y - puff.r, width: puff.r * 2.0, height: puff.r * 2.0))
            }
            // Plush cloud-white shearling fill
            RGBA.hex(0xFAF8F3).setFill(in: ctx)
            for puff in brimCenters {
                ctx.fillEllipse(in: CGRect(x: puff.pt.x - puff.r * 0.96, y: puff.pt.y - puff.r * 0.96, width: puff.r * 1.92, height: puff.r * 1.92))
            }
            // Soft taupe lower-edge fleece shading + crisp snow-white top highlights
            RGBA.hex(0xD9D2C5, 0.58).setFill(in: ctx)
            for puff in brimCenters {
                ctx.fillEllipse(in: CGRect(x: puff.pt.x - puff.r * 0.68, y: puff.pt.y + puff.r * 0.14, width: puff.r * 1.36, height: puff.r * 0.76))
            }
            RGBA.white.withAlpha(0.84).setFill(in: ctx)
            for puff in brimCenters {
                ctx.fillEllipse(in: CGRect(x: puff.pt.x - puff.r * 0.52, y: puff.pt.y - puff.r * 0.66, width: puff.r * 0.84, height: puff.r * 0.58))
            }

            // Bouncy snow-white pom-pom at the drooping tip responding gently to bounceY
            let pomCenter = CGPoint(x: tipPt.x + 2.2, y: tipPt.y + 1.8)
            let pomR: CGFloat = 6.2
            RGBA(0.08, 0.04, 0.04, 0.20).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: pomCenter.x - pomR, y: pomCenter.y - pomR + 1.8, width: pomR * 2.0, height: pomR * 2.0))

            let pomRingCount = 7
            RGBA.hex(0xB5ACA0, 0.85).setStroke(in: ctx)
            ctx.setLineWidth(1.0)
            for k in 0..<pomRingCount {
                let a = CGFloat(k) * (.pi * 2.0 / CGFloat(pomRingCount))
                let px = pomCenter.x + cos(a) * (pomR * 0.44)
                let py = pomCenter.y + sin(a) * (pomR * 0.44)
                let pr: CGFloat = 3.6
                ctx.strokeEllipse(in: CGRect(x: px - pr, y: py - pr, width: pr * 2.0, height: pr * 2.0))
            }
            RGBA.hex(0xFAF8F3).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: pomCenter.x - pomR * 0.88, y: pomCenter.y - pomR * 0.88, width: pomR * 1.76, height: pomR * 1.76))
            for k in 0..<pomRingCount {
                let a = CGFloat(k) * (.pi * 2.0 / CGFloat(pomRingCount))
                let px = pomCenter.x + cos(a) * (pomR * 0.44)
                let py = pomCenter.y + sin(a) * (pomR * 0.44)
                let pr: CGFloat = 3.45
                ctx.fillEllipse(in: CGRect(x: px - pr, y: py - pr, width: pr * 2.0, height: pr * 2.0))
            }
            RGBA.hex(0xD9D2C5, 0.56).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: pomCenter.x - pomR * 0.52, y: pomCenter.y + pomR * 0.14, width: pomR * 1.04, height: pomR * 0.62))
            RGBA.white.withAlpha(0.90).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: pomCenter.x - pomR * 0.44, y: pomCenter.y - pomR * 0.56, width: pomR * 0.72, height: pomR * 0.54))

        case .reindeerAntlers:
            // 7. 驯鹿鹿角发箍: Warm cocoa-plush headband + symmetrical branched velvety tan antlers + emerald holly & ruby berries!
            let halfW: CGFloat = 24.4 * hatWidthScale
            let rimY: CGFloat = 10.6

            // Subtle headband shadow onto forehead fur
            RGBA(0.08, 0.04, 0.02, 0.18).setStroke(in: ctx)
            ctx.setLineWidth(6.2)
            ctx.move(to: CGPoint(x: -halfW, y: rimY + 1.2))
            ctx.addQuadCurve(to: CGPoint(x: halfW, y: rimY + 1.2), control: CGPoint(x: 0, y: -1.6))
            ctx.strokePath()

            // Symmetrical branched velvety tan reindeer antlers (#9E6B42 fill, #6A4324 outline, lighter inner highlight)
            for sign: CGFloat in [-1, 1] {
                let ax = sign * 12.6 * hatWidthScale
                let ay: CGFloat = 4.2

                ctx.saveGState()
                ctx.translateBy(x: ax, y: ay)
                ctx.scaleBy(x: sign, y: 1.0)

                let antler = CGMutablePath()
                // Root left edge going up into the inner tine
                antler.move(to: CGPoint(x: -3.2, y: 0.4))
                antler.addQuadCurve(to: CGPoint(x: 2.2, y: -11.0), control: CGPoint(x: -0.6, y: -5.4))
                // Inner upper tine
                antler.addQuadCurve(to: CGPoint(x: -2.0, y: -20.0), control: CGPoint(x: -2.0, y: -15.4))
                antler.addCurve(
                    to: CGPoint(x: 2.0, y: -20.2),
                    control1: CGPoint(x: -1.8, y: -22.2),
                    control2: CGPoint(x: 1.4, y: -22.4)
                )
                antler.addQuadCurve(to: CGPoint(x: 5.8, y: -13.6), control: CGPoint(x: 3.4, y: -16.8))
                // Main tall sweeping tip
                antler.addQuadCurve(to: CGPoint(x: 11.4, y: -25.4), control: CGPoint(x: 7.4, y: -20.2))
                antler.addCurve(
                    to: CGPoint(x: 15.6, y: -24.2),
                    control1: CGPoint(x: 12.6, y: -27.8),
                    control2: CGPoint(x: 16.0, y: -26.8)
                )
                antler.addQuadCurve(to: CGPoint(x: 12.2, y: -14.2), control: CGPoint(x: 14.4, y: -19.0))
                // Outer mid tine branching outward
                antler.addQuadCurve(to: CGPoint(x: 19.6, y: -16.8), control: CGPoint(x: 16.0, y: -16.6))
                antler.addCurve(
                    to: CGPoint(x: 20.6, y: -12.8),
                    control1: CGPoint(x: 21.8, y: -16.6),
                    control2: CGPoint(x: 22.4, y: -14.0)
                )
                antler.addQuadCurve(to: CGPoint(x: 9.8, y: -8.6), control: CGPoint(x: 15.4, y: -10.8))
                // Sweeping outer beam back down to root
                antler.addQuadCurve(to: CGPoint(x: 3.6, y: 1.0), control: CGPoint(x: 7.4, y: -3.6))
                antler.closeSubpath()

                RGBA.hex(0x9E6B42).setFill(in: ctx)
                ctx.addPath(antler)
                ctx.fillPath()

                // Soft lighter velvety inner highlight along main curve & tines
                ctx.saveGState()
                ctx.addPath(antler)
                ctx.clip()
                RGBA.hex(0xC69367, 0.56).setStroke(in: ctx)
                ctx.setLineWidth(2.4)
                ctx.move(to: CGPoint(x: -0.4, y: -1.5))
                ctx.addQuadCurve(to: CGPoint(x: 12.4, y: -24.4), control: CGPoint(x: 5.8, y: -12.8))
                ctx.move(to: CGPoint(x: 2.8, y: -12.4))
                ctx.addLine(to: CGPoint(x: -0.2, y: -19.8))
                ctx.move(to: CGPoint(x: 10.6, y: -11.6))
                ctx.addLine(to: CGPoint(x: 18.8, y: -14.8))
                ctx.strokePath()
                ctx.restoreGState()

                RGBA.hex(0x6A4324, 0.94).setStroke(in: ctx)
                ctx.setLineWidth(1.2)
                ctx.addPath(antler)
                ctx.strokePath()

                // Tiny plush root collar cuff where antler joins headband
                RGBA.hex(0x7D4F2E).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: -4.2, y: -1.4, width: 8.4, height: 3.8))
                RGBA.hex(0x52311A, 0.85).setStroke(in: ctx)
                ctx.setLineWidth(0.95)
                ctx.strokeEllipse(in: CGRect(x: -4.2, y: -1.4, width: 8.4, height: 3.8))

                ctx.restoreGState()
            }

            // Cozy warm cocoa-plush headband arc hugging the crown
            let band = CGMutablePath()
            band.move(to: CGPoint(x: -halfW, y: rimY))
            band.addQuadCurve(to: CGPoint(x: halfW, y: rimY), control: CGPoint(x: 0, y: -3.2))

            RGBA.hex(0x4D2E1A, 0.94).setStroke(in: ctx)
            ctx.setLineWidth(7.2)
            ctx.addPath(band)
            ctx.strokePath()

            RGBA.hex(0x7B4E30).setStroke(in: ctx)
            ctx.setLineWidth(5.0)
            ctx.addPath(band)
            ctx.strokePath()

            RGBA.hex(0xAB7A56, 0.60).setStroke(in: ctx)
            ctx.setLineWidth(1.6)
            ctx.move(to: CGPoint(x: -halfW * 0.88, y: rimY - 1.2))
            ctx.addQuadCurve(to: CGPoint(x: halfW * 0.88, y: rimY - 1.2), control: CGPoint(x: 0, y: -4.2))
            ctx.strokePath()

            // Cute pair of emerald holly leaves (#2B7A4B) + twin ruby berries (#D92638) centered on forehead band!
            let hollyY: CGFloat = 3.2
            for sign: CGFloat in [-1, 1] {
                ctx.saveGState()
                ctx.translateBy(x: 0, y: hollyY)
                ctx.scaleBy(x: sign, y: 1.0)
                ctx.rotate(by: -0.18)

                let leaf = CGMutablePath()
                leaf.move(to: CGPoint(x: 0, y: 0))
                leaf.addQuadCurve(to: CGPoint(x: 5.2, y: -3.4), control: CGPoint(x: 2.4, y: -3.2))
                leaf.addQuadCurve(to: CGPoint(x: 11.4, y: -1.4), control: CGPoint(x: 8.2, y: -3.8))
                leaf.addQuadCurve(to: CGPoint(x: 7.4, y: 2.6), control: CGPoint(x: 10.0, y: 1.4))
                leaf.addQuadCurve(to: CGPoint(x: 0, y: 0), control: CGPoint(x: 4.0, y: 3.4))
                leaf.closeSubpath()

                RGBA.hex(0x2B7A4B).setFill(in: ctx)
                ctx.addPath(leaf)
                ctx.fillPath()
                RGBA.hex(0x164A2B, 0.90).setStroke(in: ctx)
                ctx.setLineWidth(0.95)
                ctx.addPath(leaf)
                ctx.strokePath()

                RGBA.hex(0x63BD86, 0.72).setStroke(in: ctx)
                ctx.setLineWidth(0.85)
                ctx.move(to: CGPoint(x: 1.2, y: 0))
                ctx.addLine(to: CGPoint(x: 8.8, y: -0.8))
                ctx.strokePath()

                ctx.restoreGState()
            }

            // Twin glossy ruby holly berries
            for (bx, by): (CGFloat, CGFloat) in [(-2.3, hollyY + 0.6), (2.3, hollyY + 0.6)] {
                let br: CGFloat = 2.65
                let bRect = CGRect(x: bx - br, y: by - br, width: br * 2.0, height: br * 2.0)
                RGBA.hex(0xD92638).setFill(in: ctx)
                ctx.fillEllipse(in: bRect)
                RGBA.hex(0x82101B, 0.92).setStroke(in: ctx)
                ctx.setLineWidth(0.85)
                ctx.strokeEllipse(in: bRect)
                RGBA.white.withAlpha(0.88).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: bx - 1.1, y: by - 1.2, width: 1.4, height: 1.2))
            }
        }

        ctx.restoreGState()
    }

    private static func drawNeckAccessory(
        in ctx: CGContext,
        seatX: CGFloat,
        seatY: CGFloat,
        headCenter: CGPoint,
        breath: CGFloat,
        physics: CatPhysics,
        coat: CatCoatTheme,
        isFlipped: Bool
    ) {
        let acc = physics.assignedAccessory
        guard acc != .none else { return }
        _ = seatX
        _ = seatY

        let lie = max(0, min(1, physics.lieIntensity.value))
        let lieS = lie * lie * (3.0 - 2.0 * lie)

        let isExotic = (coat == .exoticMimi)
        let isDobby = (coat == .munchkinDobby)

        let neckHalfW: CGFloat
        switch coat {
        case .goldenDatou:    neckHalfW = 50.2
        case .chinchillaYige: neckHalfW = 47.8
        case .exoticMimi:     neckHalfW = 47.2
        case .silverShaded:   neckHalfW = 46.0
        case .ragdollTagore:  neckHalfW = 45.8
        case .munchkinDobby:  neckHalfW = 43.2
        case .silverWuhua:    neckHalfW = 42.2
        case .siamese:        neckHalfW = 36.5
        case .tabbyNaonao:    neckHalfW = 35.2
        case .tabbyMittens:   neckHalfW = 34.8
        default:              neckHalfW = 40.5
        }

        let jiggleAmp = min(1.0, physics.accessoryJigglePhase / 1.4)
        let jiggleVal = physics.accessoryJigglePhase > 0.001 ? sin(physics.accessoryJigglePhase) * jiggleAmp : 0.0
        let jiggleY = jiggleVal * 2.6 + (1.0 - physics.bodySquash.value) * 1.8
        let sway = sin(physics.time * 2.3) * (0.032 * (1.0 - lieS * 0.8))
            + jiggleVal * 0.14
            + physics.bodyTilt.value * 0.35
            + breath * 0.012
        let collarYOffset: CGFloat = isDobby ? 27.6 : (isExotic ? 28.8 : 30.5)
        let collarCenter = CGPoint(
            x: headCenter.x + physics.headYaw.value * 2.2,
            y: headCenter.y + collarYOffset - lieS * (isDobby ? 4.8 : 5.5) + max(-2.5, physics.headPitch.value * 3.2)
        )
        let tailScaleY = max(0.50, 1.0 - lieS * 0.46)
        let collarTilt = physics.headTilt.value * 0.55 + physics.bodyTilt.value * 0.45

        drawAccessoryGraphic(
            in: ctx,
            accessory: acc,
            center: collarCenter,
            neckHalfW: neckHalfW,
            tilt: collarTilt,
            sway: sway,
            jiggleY: jiggleY,
            tailScaleY: tailScaleY,
            isFlipped: isFlipped,
            lieS: lieS
        )
    }

    private static func drawAccessoryGraphic(
        in ctx: CGContext,
        accessory: CatAccessory,
        center: CGPoint,
        neckHalfW: CGFloat,
        tilt: CGFloat,
        sway: CGFloat,
        jiggleY: CGFloat,
        tailScaleY: CGFloat,
        isFlipped: Bool,
        lieS: CGFloat = 0.0
    ) {
        guard accessory != .none else { return }

        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y + jiggleY * 0.45)
        ctx.rotate(by: tilt)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        switch accessory {
        case .none:
            break

        case .fuScarfCollar:
            // 福字云肩围脖: 5-petal scalloped crimson crochet cloud collar (#C81D25 + #9E131A knit arcs),
            // cream scalloped picot border (#F5EFE6), 3 gold `福` glyphs (#F0C54A / #C48F1B shadow) on front 3 petals,
            // and 5 golden-cream beads (#DFB448) + 5 crimson silk tassels with sleep anti-clipping tuck!
            let spreadScale = max(1.0, min(1.18, neckHalfW / 41.5))
            let cloudHalfW: CGFloat = 34.0 * spreadScale
            let dropScale = max(0.56, min(1.0, tailScaleY))
            let outerTuck: CGFloat = lieS > 0.5 ? (1.0 - 0.12 * min(1.0, (lieS - 0.5) / 0.5)) : 1.0
            let tasselLen: CGFloat = 7.5 * max(0.42, 1.0 - lieS * 0.54)

            // 5 petal specs along the curved neckline arc: (centerXFrac, topY, petalRx, petalRy, angle, hasFu)
            let petals: [(xFrac: CGFloat, baseY: CGFloat, rx: CGFloat, ry: CGFloat, rot: CGFloat, hasFu: Bool)] = [
                (-0.80, -3.2, 8.6 * spreadScale, 10.6 * dropScale,  0.38, false),
                (-0.42,  0.8, 9.2 * spreadScale, 12.2 * dropScale,  0.19, true),
                ( 0.00,  2.4, 9.8 * spreadScale, 13.0 * dropScale,  0.00, true),
                ( 0.42,  0.8, 9.2 * spreadScale, 12.2 * dropScale, -0.19, true),
                ( 0.80, -3.2, 8.6 * spreadScale, 10.6 * dropScale, -0.38, false)
            ]

            // 1. Soft chest shadow beneath the 5-petal cloud collar
            ctx.saveGState()
            ctx.translateBy(x: 0, y: 2.0)
            RGBA(0.08, 0.02, 0.02, 0.22).setFill(in: ctx)
            for p in petals {
                let px = p.xFrac * cloudHalfW
                ctx.saveGState()
                ctx.translateBy(x: px, y: p.baseY + p.ry * 0.52)
                ctx.rotate(by: p.rot)
                ctx.fillEllipse(in: CGRect(x: -p.rx, y: -p.ry * 0.62, width: p.rx * 2.0, height: p.ry * 1.24))
                ctx.restoreGState()
            }
            ctx.restoreGState()

            // 2. Curved crimson crocheted neckband hugging the collar (adapts cleanly to wide necks!)
            let band = CGMutablePath()
            band.move(to: CGPoint(x: -neckHalfW * 0.96, y: -8.6))
            band.addQuadCurve(to: CGPoint(x: neckHalfW * 0.96, y: -8.6), control: CGPoint(x: 0, y: 3.4))
            band.addQuadCurve(to: CGPoint(x: neckHalfW * 0.94, y: -2.4), control: CGPoint(x: neckHalfW * 1.02, y: -5.6))
            band.addQuadCurve(to: CGPoint(x: -neckHalfW * 0.94, y: -2.4), control: CGPoint(x: 0, y: 10.2))
            band.addQuadCurve(to: CGPoint(x: -neckHalfW * 0.96, y: -8.6), control: CGPoint(x: -neckHalfW * 1.02, y: -5.6))
            band.closeSubpath()

            RGBA.hex(0xC81D25).setFill(in: ctx)
            ctx.addPath(band)
            ctx.fillPath()
            RGBA.hex(0x9E131A, 0.85).setStroke(in: ctx)
            ctx.setLineWidth(1.10)
            ctx.addPath(band)
            ctx.strokePath()

            // Cream crochet edge piping along the upper collar neckline
            RGBA.hex(0xF5EFE6, 0.92).setStroke(in: ctx)
            ctx.setLineWidth(1.25)
            ctx.move(to: CGPoint(x: -neckHalfW * 0.92, y: -8.2))
            ctx.addQuadCurve(to: CGPoint(x: neckHalfW * 0.92, y: -8.2), control: CGPoint(x: 0, y: 3.6))
            ctx.strokePath()

            // 3. Five overlapping scalloped crimson crochet cloud petals (outer -> mid -> center so front petals layer cleanly!)
            let drawOrder = [0, 4, 1, 3, 2]
            for idx in drawOrder {
                let p = petals[idx]
                let px = p.xFrac * cloudHalfW
                let py = p.baseY
                let prx = p.rx
                let pry = p.ry

                ctx.saveGState()
                ctx.translateBy(x: px, y: py)
                ctx.rotate(by: p.rot)

                // Scalloped cloud-petal silhouette
                let petal = CGMutablePath()
                petal.move(to: CGPoint(x: -prx * 0.94, y: -1.6))
                petal.addCurve(
                    to: CGPoint(x: -prx * 0.44, y: pry * 0.98),
                    control1: CGPoint(x: -prx * 1.12, y: pry * 0.45),
                    control2: CGPoint(x: -prx * 0.88, y: pry * 0.95)
                )
                petal.addQuadCurve(
                    to: CGPoint(x: prx * 0.44, y: pry * 0.98),
                    control: CGPoint(x: 0, y: pry * 1.24)
                )
                petal.addCurve(
                    to: CGPoint(x: prx * 0.94, y: -1.6),
                    control1: CGPoint(x: prx * 0.88, y: pry * 0.95),
                    control2: CGPoint(x: prx * 1.12, y: pry * 0.45)
                )
                petal.closeSubpath()

                // Cream scalloped picot border (#F5EFE6) peeking around the lower petal rim!
                ctx.saveGState()
                RGBA.hex(0xF5EFE6, 0.96).setStroke(in: ctx)
                ctx.setLineWidth(2.65)
                ctx.addPath(petal)
                ctx.strokePath()
                // Tiny picot lace dots along lower scallop rim
                RGBA.hex(0xF5EFE6, 0.96).setFill(in: ctx)
                for k in -2...2 {
                    let ang = CGFloat(k) * 0.34 + .pi * 0.5
                    let dotX = cos(ang) * prx * 0.98
                    let dotY = sin(ang) * pry * 1.06
                    ctx.fillEllipse(in: CGRect(x: dotX - 1.25, y: dotY - 1.25, width: 2.5, height: 2.5))
                }
                ctx.restoreGState()

                // Rich crimson crochet fill (#C81D25)
                RGBA.hex(0xC81D25).setFill(in: ctx)
                ctx.addPath(petal)
                ctx.fillPath()

                // Subtle #9E131A concentric crochet knit arc texture clipped inside petal
                ctx.saveGState()
                ctx.addPath(petal)
                ctx.clip()
                RGBA.hex(0x9E131A, 0.72).setStroke(in: ctx)
                ctx.setLineWidth(1.0)
                for row in 1...3 {
                    let rFrac = CGFloat(row) * 0.28
                    let arcY = pry * rFrac
                    ctx.move(to: CGPoint(x: -prx * 0.92, y: arcY - 2.0))
                    ctx.addQuadCurve(to: CGPoint(x: prx * 0.92, y: arcY - 2.0), control: CGPoint(x: 0, y: arcY + 3.0))
                }
                ctx.strokePath()
                ctx.restoreGState()

                // Subtle inner shadow outline so overlapping petals separate crisply
                RGBA.hex(0x9E131A, 0.82).setStroke(in: ctx)
                ctx.setLineWidth(0.95)
                ctx.addPath(petal)
                ctx.strokePath()

                // 4. Delicate gold `福` glyph (#F0C54A with #C48F1B soft shadow) centered on the front 3 petals!
                if p.hasFu {
                    ctx.saveGState()
                    ctx.translateBy(x: 0, y: pry * 0.52)
                    if isFlipped {
                        ctx.scaleBy(x: -1, y: 1)
                    }
                    let fuShadow = cachedTextLine("福", styleID: 9)
                    let fuGold = cachedTextLine("福", styleID: 8)
                    drawCenteredTextLine(fuShadow, in: ctx, centerX: 0.45, centerY: 0.55)
                    drawCenteredTextLine(fuGold, in: ctx, centerX: 0.0, centerY: 0.0)
                    ctx.restoreGState()
                }
                ctx.restoreGState()
            }

            // 5. Five golden-cream beads (#DFB448) + 5 crimson silk tassels hanging below petal tips
            //    (outer tassels tuck inward 12% when lieS > 0.5 so ZERO keyboard/desk clipping during sleep!)
            for (idx, p) in petals.enumerated() {
                let isOuter = (idx == 0 || idx == 4)
                let xTuck: CGFloat = isOuter ? outerTuck : (1.0 - (1.0 - outerTuck) * 0.35)
                let tipBaseX = p.xFrac * cloudHalfW * xTuck
                let tipBaseY = p.baseY + p.ry * 1.12
                let localSway = sway * (1.0 + abs(p.xFrac) * 0.35)

                ctx.saveGState()
                ctx.translateBy(x: tipBaseX, y: tipBaseY)
                ctx.rotate(by: localSway)

                // Golden-cream bead (#DFB448) with highlight
                let beadR: CGFloat = 1.95
                RGBA.hex(0xA87C1F, 0.85).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: -beadR - 0.3, y: -0.2, width: (beadR + 0.3) * 2.0, height: (beadR + 0.3) * 2.0))
                RGBA.hex(0xDFB448).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: -beadR, y: 0.0, width: beadR * 2.0, height: beadR * 2.0))
                RGBA.hex(0xFFF3BF, 0.85).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: -0.9, y: 0.5, width: 1.2, height: 1.2))

                // Crimson silk tassel strands hanging cleanly below the bead
                let topY: CGFloat = beadR * 1.9
                let botY: CGFloat = topY + tasselLen
                let fanW: CGFloat = 2.15
                let tasselBody = CGMutablePath()
                tasselBody.move(to: CGPoint(x: -0.85, y: topY))
                tasselBody.addLine(to: CGPoint(x: 0.85, y: topY))
                tasselBody.addLine(to: CGPoint(x: fanW, y: botY))
                tasselBody.addQuadCurve(to: CGPoint(x: -fanW, y: botY), control: CGPoint(x: 0, y: botY + 1.1))
                tasselBody.closeSubpath()

                RGBA.hex(0xC81D25).setFill(in: ctx)
                ctx.addPath(tasselBody)
                ctx.fillPath()

                // Delicate dark crimson silk thread texture lines
                RGBA.hex(0x9E131A, 0.82).setStroke(in: ctx)
                ctx.setLineWidth(0.68)
                for sdx: CGFloat in [-1.1, 0.0, 1.1] {
                    ctx.move(to: CGPoint(x: sdx * 0.45, y: topY + 0.4))
                    ctx.addLine(to: CGPoint(x: sdx, y: botY + 0.2))
                }
                ctx.strokePath()
                ctx.restoreGState()
            }

        case .luckyRedScarf:
            // 1. 招财红围脖 (Photo 3 exact match!): Chunky crimson knitted wrap + viewer-left ribbed scarf tail + golden cloud-bordered vertical `招财` badge!
            let tailW: CGFloat = 21.6
            let tailH: CGFloat = 27.5 * tailScaleY

            // 1a. Hanging ribbed red scarf tail angled toward viewer-left (Photo 3!)
            ctx.saveGState()
            ctx.translateBy(x: -3.2, y: 5.2 + jiggleY * 0.25)
            ctx.rotate(by: 0.22 + sway) // Rotates bottom toward viewer-left (-x)!

            // Soft chest shadow under scarf tail
            RGBA(0.08, 0.02, 0.02, 0.24).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -tailW * 0.52 + 1.0, y: 2.0, width: tailW * 1.04, height: tailH + 2.5))

            let tailPath = CGMutablePath()
            tailPath.move(to: CGPoint(x: -tailW * 0.46, y: 0))
            tailPath.addLine(to: CGPoint(x: tailW * 0.46, y: 0))
            tailPath.addQuadCurve(to: CGPoint(x: tailW * 0.52, y: tailH - 2.6), control: CGPoint(x: tailW * 0.52, y: tailH * 0.52))
            // Cozy scalloped ribbed knit bottom hem (4 knit ribs!)
            let hemSegs = 4
            for k in 0..<hemSegs {
                let u0 = CGFloat(k) / CGFloat(hemSegs)
                let u1 = CGFloat(k + 1) / CGFloat(hemSegs)
                let x1 = tailW * 0.52 - u1 * (tailW * 1.04)
                let xm = tailW * 0.52 - (u0 + u1) * 0.5 * (tailW * 1.04)
                tailPath.addQuadCurve(to: CGPoint(x: x1, y: tailH - 2.6), control: CGPoint(x: xm, y: tailH + 1.6))
            }
            tailPath.addQuadCurve(to: CGPoint(x: -tailW * 0.46, y: 0), control: CGPoint(x: -tailW * 0.52, y: tailH * 0.52))
            tailPath.closeSubpath()

            RGBA.hex(0xBE1E26).setFill(in: ctx)
            ctx.addPath(tailPath)
            ctx.fillPath()

            ctx.saveGState()
            ctx.addPath(tailPath)
            ctx.clip()
            // Lengthwise knit rib valleys (#9B141C) & warm yarn ridge highlights (#D93840)
            for rxOff: CGFloat in [-7.6, -3.8, 0.0, 3.8, 7.6] {
                RGBA.hex(0x9B141C, 0.88).setStroke(in: ctx)
                ctx.setLineWidth(1.65)
                ctx.move(to: CGPoint(x: rxOff * 0.92, y: 1.5))
                ctx.addLine(to: CGPoint(x: rxOff, y: tailH - 1.2))
                ctx.strokePath()

                RGBA.hex(0xD93840, 0.52).setStroke(in: ctx)
                ctx.setLineWidth(0.85)
                ctx.move(to: CGPoint(x: (rxOff + 1.5) * 0.92, y: 1.5))
                ctx.addLine(to: CGPoint(x: rxOff + 1.5, y: tailH - 1.5))
                ctx.strokePath()
            }
            ctx.restoreGState()

            RGBA.hex(0x8C1118, 0.92).setStroke(in: ctx)
            ctx.setLineWidth(1.25)
            ctx.addPath(tailPath)
            ctx.strokePath()
            ctx.restoreGState()

            // 1b. Chunky cozy crimson-red knitted neck wrap (#BE1E26 base, #8C1118 shadow rim)
            let wrap = CGMutablePath()
            wrap.move(to: CGPoint(x: -neckHalfW, y: -9.8))
            wrap.addQuadCurve(to: CGPoint(x: neckHalfW, y: -9.8), control: CGPoint(x: 0, y: 2.2))
            wrap.addQuadCurve(to: CGPoint(x: neckHalfW + 1.6, y: -0.2), control: CGPoint(x: neckHalfW + 3.4, y: -5.2))
            wrap.addQuadCurve(to: CGPoint(x: -(neckHalfW + 1.6), y: -0.2), control: CGPoint(x: 0, y: 16.5))
            wrap.addQuadCurve(to: CGPoint(x: -neckHalfW, y: -9.8), control: CGPoint(x: -(neckHalfW + 3.4), y: -5.2))
            wrap.closeSubpath()

            // Underside neck wrap shadow
            ctx.saveGState()
            ctx.translateBy(x: 0, y: 2.0)
            RGBA(0.08, 0.02, 0.02, 0.22).setFill(in: ctx)
            ctx.addPath(wrap)
            ctx.fillPath()
            ctx.restoreGState()

            RGBA.hex(0xBE1E26).setFill(in: ctx)
            ctx.addPath(wrap)
            ctx.fillPath()

            // Vertical knit rib strokes (#9B141C + #D93840) spaced along the curved collar wrap
            ctx.saveGState()
            ctx.addPath(wrap)
            ctx.clip()
            let ribCount = 13
            for i in 0..<ribCount {
                let u = CGFloat(i) / CGFloat(ribCount - 1) // 0 .. 1
                let x = -neckHalfW + u * (neckHalfW * 2.0)
                let midFactor = 1.0 - pow((u - 0.5) * 2.0, 2)
                let yTop = -9.8 + midFactor * 6.0
                let yBot = -0.2 + midFactor * 8.4
                let tiltX = (0.5 - u) * 3.0

                RGBA.hex(0x9B141C, 0.86).setStroke(in: ctx)
                ctx.setLineWidth(1.75)
                ctx.move(to: CGPoint(x: x + tiltX, y: yTop - 1.5))
                ctx.addLine(to: CGPoint(x: x - tiltX, y: yBot + 1.5))
                ctx.strokePath()

                RGBA.hex(0xD93840, 0.48).setStroke(in: ctx)
                ctx.setLineWidth(0.85)
                ctx.move(to: CGPoint(x: x + 1.8 + tiltX, y: yTop - 1.5))
                ctx.addLine(to: CGPoint(x: x + 1.8 - tiltX, y: yBot + 1.5))
                ctx.strokePath()
            }
            ctx.restoreGState()

            RGBA.hex(0x8C1118, 0.92).setStroke(in: ctx)
            ctx.setLineWidth(1.30)
            ctx.addPath(wrap)
            ctx.strokePath()

            // 1c. Vertical crimson-red badge with golden cloud-corner border (#ECC765) & upright gold `招` over `财` on overlap knot!
            ctx.saveGState()
            ctx.translateBy(x: 4.4, y: 7.4 + jiggleY * 0.20)
            ctx.rotate(by: -0.14 + sway * 0.35)

            let bw: CGFloat = 13.8
            let bh: CGFloat = 22.8
            let plaqueRect = CGRect(x: -bw * 0.5, y: -bh * 0.5, width: bw, height: bh)
            let plaqueOuter = CGPath(roundedRect: plaqueRect, cornerWidth: 3.6, cornerHeight: 3.6, transform: nil)

            RGBA.hex(0xB3161E).setFill(in: ctx)
            ctx.addPath(plaqueOuter)
            ctx.fillPath()
            RGBA.hex(0x780B11, 0.94).setStroke(in: ctx)
            ctx.setLineWidth(1.0)
            ctx.addPath(plaqueOuter)
            ctx.strokePath()

            // Golden cloud-corner auspicious border (#ECC765) matching Photo 3!
            let ir = plaqueRect.insetBy(dx: 1.55, dy: 1.55)
            let cw: CGFloat = 2.3
            let cloudFrame = CGMutablePath()
            cloudFrame.move(to: CGPoint(x: ir.minX + cw, y: ir.minY))
            cloudFrame.addLine(to: CGPoint(x: ir.maxX - cw, y: ir.minY))
            cloudFrame.addQuadCurve(to: CGPoint(x: ir.maxX, y: ir.minY + cw), control: CGPoint(x: ir.maxX - cw * 0.25, y: ir.minY + cw * 0.25))
            cloudFrame.addLine(to: CGPoint(x: ir.maxX, y: ir.maxY - cw))
            cloudFrame.addQuadCurve(to: CGPoint(x: ir.maxX - cw, y: ir.maxY), control: CGPoint(x: ir.maxX - cw * 0.25, y: ir.maxY - cw * 0.25))
            cloudFrame.addLine(to: CGPoint(x: ir.minX + cw, y: ir.maxY))
            cloudFrame.addQuadCurve(to: CGPoint(x: ir.minX, y: ir.maxY - cw), control: CGPoint(x: ir.minX + cw * 0.25, y: ir.maxY - cw * 0.25))
            cloudFrame.addLine(to: CGPoint(x: ir.minX, y: ir.minY + cw))
            cloudFrame.addQuadCurve(to: CGPoint(x: ir.minX + cw, y: ir.minY), control: CGPoint(x: ir.minX + cw * 0.25, y: ir.minY + cw * 0.25))
            cloudFrame.closeSubpath()

            RGBA.hex(0xECC765).setStroke(in: ctx)
            ctx.setLineWidth(1.15)
            ctx.addPath(cloudFrame)
            ctx.strokePath()

            // Tiny golden ruyi cloud motif at bottom center of badge (Photo 3 detail!)
            RGBA.hex(0xECC765).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -1.8, y: ir.maxY - 2.3, width: 3.6, height: 1.8))

            // Crisp upright gold vertical text `招` over `财` (counter-mirrored if isFlipped so glyphs are NEVER backwards!)
            ctx.saveGState()
            if isFlipped {
                ctx.scaleBy(x: -1, y: 1)
            }
            let zhaoShadow = cachedTextLine("招", styleID: 7)
            let caiShadow  = cachedTextLine("财", styleID: 7)
            let zhaoGold   = cachedTextLine("招", styleID: 6)
            let caiGold    = cachedTextLine("财", styleID: 6)

            drawCenteredTextLine(zhaoShadow, in: ctx, centerX: 0.3, centerY: -4.5 + 0.5)
            drawCenteredTextLine(caiShadow,  in: ctx, centerX: 0.3, centerY:  3.8 + 0.5)
            drawCenteredTextLine(zhaoGold,   in: ctx, centerX: 0.0, centerY: -4.5)
            drawCenteredTextLine(caiGold,    in: ctx, centerX: 0.0, centerY:  3.8)
            ctx.restoreGState()

            ctx.restoreGState()

        case .plaidScarf:
            // 2. 英伦格纹围巾: Warm camel/cream/red check wool scarf + yarn fringe!
            let tailW: CGFloat = 19.5
            let tailH: CGFloat = 24.5 * tailScaleY

            // 2a. Draped tartan scarf tail with yarn fringe tassels
            ctx.saveGState()
            ctx.translateBy(x: 5.5, y: 5.0 + jiggleY * 0.22)
            ctx.rotate(by: -0.15 + sway)

            // Fringe tassels along bottom hem
            for idx in 0..<6 {
                let fx = -tailW * 0.42 + CGFloat(idx) * (tailW * 0.84 / 5.0)
                (idx % 2 == 0 ? RGBA.hex(0xD8B485) : RGBA.hex(0xF5EFE4)).setStroke(in: ctx)
                ctx.setLineWidth(1.5)
                ctx.move(to: CGPoint(x: fx, y: tailH - 1.0))
                ctx.addLine(to: CGPoint(x: fx + (idx % 2 == 0 ? -0.5 : 0.5), y: tailH + 4.4))
                ctx.strokePath()
            }

            let tailRect = CGRect(x: -tailW * 0.5, y: 0, width: tailW, height: tailH)
            let tailPath = CGPath(roundedRect: tailRect, cornerWidth: 3.5, cornerHeight: 3.5, transform: nil)
            RGBA.hex(0xC89F6D).setFill(in: ctx)
            ctx.addPath(tailPath)
            ctx.fillPath()

            ctx.saveGState()
            ctx.addPath(tailPath)
            ctx.clip()
            // Cream & charcoal & red check stripes on tail
            RGBA.hex(0xF6F0E4, 0.58).setStroke(in: ctx)
            ctx.setLineWidth(3.2)
            ctx.move(to: CGPoint(x: -3.2, y: -2)); ctx.addLine(to: CGPoint(x: -3.2, y: tailH + 2))
            ctx.move(to: CGPoint(x: -12, y: tailH * 0.42)); ctx.addLine(to: CGPoint(x: 12, y: tailH * 0.42))
            ctx.strokePath()

            RGBA.hex(0x2B231C, 0.58).setStroke(in: ctx)
            ctx.setLineWidth(1.3)
            for dx: CGFloat in [-6.8, 3.8] {
                ctx.move(to: CGPoint(x: dx, y: -2)); ctx.addLine(to: CGPoint(x: dx, y: tailH + 2))
            }
            for dy: CGFloat in [tailH * 0.24, tailH * 0.74] {
                ctx.move(to: CGPoint(x: -12, y: dy)); ctx.addLine(to: CGPoint(x: 12, y: dy))
            }
            ctx.strokePath()

            RGBA.hex(0xC92A2A, 0.68).setStroke(in: ctx)
            ctx.setLineWidth(0.95)
            ctx.move(to: CGPoint(x: 0.4, y: -2)); ctx.addLine(to: CGPoint(x: 0.4, y: tailH + 2))
            ctx.move(to: CGPoint(x: -12, y: tailH * 0.58)); ctx.addLine(to: CGPoint(x: 12, y: tailH * 0.58))
            ctx.strokePath()
            ctx.restoreGState()

            RGBA.hex(0x7D5B34, 0.90).setStroke(in: ctx)
            ctx.setLineWidth(1.15)
            ctx.addPath(tailPath)
            ctx.strokePath()
            ctx.restoreGState()

            // 2b. Folded camel tartan neck wrap
            let wrap = CGMutablePath()
            wrap.move(to: CGPoint(x: -neckHalfW, y: -9.2))
            wrap.addQuadCurve(to: CGPoint(x: neckHalfW, y: -9.2), control: CGPoint(x: 0, y: 2.0))
            wrap.addQuadCurve(to: CGPoint(x: neckHalfW + 1.2, y: -0.8), control: CGPoint(x: neckHalfW + 2.8, y: -5.0))
            wrap.addQuadCurve(to: CGPoint(x: -(neckHalfW + 1.2), y: -0.8), control: CGPoint(x: 0, y: 15.2))
            wrap.addQuadCurve(to: CGPoint(x: -neckHalfW, y: -9.2), control: CGPoint(x: -(neckHalfW + 2.8), y: -5.0))
            wrap.closeSubpath()

            RGBA.hex(0xC89F6D).setFill(in: ctx)
            ctx.addPath(wrap)
            ctx.fillPath()

            ctx.saveGState()
            ctx.addPath(wrap)
            ctx.clip()
            // Horizontal curved cream & red tartan weave along collar
            RGBA.hex(0xF6F0E4, 0.55).setStroke(in: ctx)
            ctx.setLineWidth(2.8)
            ctx.move(to: CGPoint(x: -neckHalfW - 4, y: -5.2))
            ctx.addQuadCurve(to: CGPoint(x: neckHalfW + 4, y: -5.2), control: CGPoint(x: 0, y: 8.4))
            ctx.strokePath()

            RGBA.hex(0x2B231C, 0.56).setStroke(in: ctx)
            ctx.setLineWidth(1.3)
            for xTick: CGFloat in [-30, -18, -6, 6, 18, 30] {
                ctx.move(to: CGPoint(x: xTick, y: -14))
                ctx.addLine(to: CGPoint(x: xTick, y: 18))
            }
            ctx.strokePath()

            RGBA.hex(0xC92A2A, 0.68).setStroke(in: ctx)
            ctx.setLineWidth(0.95)
            for xRed: CGFloat in [-24, 0, 24] {
                ctx.move(to: CGPoint(x: xRed, y: -14))
                ctx.addLine(to: CGPoint(x: xRed, y: 18))
            }
            ctx.move(to: CGPoint(x: -neckHalfW - 4, y: -2.8))
            ctx.addQuadCurve(to: CGPoint(x: neckHalfW + 4, y: -2.8), control: CGPoint(x: 0, y: 11.2))
            ctx.strokePath()
            ctx.restoreGState()

            RGBA.hex(0x7D5B34, 0.92).setStroke(in: ctx)
            ctx.setLineWidth(1.2)
            ctx.addPath(wrap)
            ctx.strokePath()

        case .sageKnitBib:
            // 3. 奶油绿花边围兜: Scalloped pastel sage-green crochet ruff + cream lace edge + 2 cute cream pom-poms!
            let spanW = neckHalfW * 0.98
            let petalCount = 7
            let bib = CGMutablePath()
            bib.move(to: CGPoint(x: -spanW, y: -8.5))
            bib.addQuadCurve(to: CGPoint(x: spanW, y: -8.5), control: CGPoint(x: 0, y: 2.2))

            // 7 plump crochet scallops sweeping from right to left around the chest!
            for k in 0..<petalCount {
                let u0 = CGFloat(k) / CGFloat(petalCount)
                let u1 = CGFloat(k + 1) / CGFloat(petalCount)
                let um = (u0 + u1) * 0.5
                let x1 = spanW - u1 * (spanW * 2.0)
                let xm = spanW - um * (spanW * 2.0)
                let arch1 = 1.0 - pow((u1 - 0.5) * 2.0, 2)
                let archM = 1.0 - pow((um - 0.5) * 2.0, 2)
                let y1 = -3.5 + arch1 * 12.0
                let ym =  2.8 + archM * 14.5
                bib.addQuadCurve(to: CGPoint(x: x1, y: y1), control: CGPoint(x: xm, y: ym))
            }
            bib.closeSubpath()

            // Soft chest drop shadow
            ctx.saveGState()
            ctx.translateBy(x: 0, y: 1.8)
            RGBA(0.06, 0.08, 0.07, 0.18).setFill(in: ctx)
            ctx.addPath(bib)
            ctx.fillPath()
            ctx.restoreGState()

            RGBA.hex(0xA6CCB0).setFill(in: ctx)
            ctx.addPath(bib)
            ctx.fillPath()

            // Delicate cream crochet lace edge + sage stitch lines
            RGBA.hex(0xFAF6EC, 0.94).setStroke(in: ctx)
            ctx.setLineWidth(2.1)
            ctx.addPath(bib)
            ctx.strokePath()

            RGBA.hex(0x638C70, 0.88).setStroke(in: ctx)
            ctx.setLineWidth(1.0)
            ctx.addPath(bib)
            ctx.strokePath()

            // Upper knitted neck band
            let band = CGMutablePath()
            band.move(to: CGPoint(x: -spanW, y: -8.2))
            band.addQuadCurve(to: CGPoint(x: spanW, y: -8.2), control: CGPoint(x: 0, y: 2.8))
            RGBA.hex(0x7DA88B).setStroke(in: ctx)
            ctx.setLineWidth(3.2)
            ctx.addPath(band)
            ctx.strokePath()

            // Center cream yarn tie cords + 2 fluffy cream pom-pom balls!
            ctx.saveGState()
            ctx.translateBy(x: 0, y: -1.0)
            ctx.rotate(by: sway * 1.1)
            RGBA.hex(0xD8CEBA, 0.95).setStroke(in: ctx)
            ctx.setLineWidth(1.35)
            ctx.move(to: .zero); ctx.addQuadCurve(to: CGPoint(x: -5.2, y: 12.5 * tailScaleY), control: CGPoint(x: -3.2, y: 6.0))
            ctx.move(to: .zero); ctx.addQuadCurve(to: CGPoint(x:  5.2, y: 13.5 * tailScaleY), control: CGPoint(x:  3.2, y: 6.5))
            ctx.strokePath()

            for (px, py): (CGFloat, CGFloat) in [(-5.4, 13.2 * tailScaleY), (5.4, 14.2 * tailScaleY)] {
                let pr: CGFloat = 4.1
                RGBA.hex(0xFAF6EC).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: px - pr, y: py - pr, width: pr * 2, height: pr * 2))
                RGBA.hex(0xC2B7A1, 0.90).setStroke(in: ctx)
                ctx.setLineWidth(0.95)
                ctx.strokeEllipse(in: CGRect(x: px - pr, y: py - pr, width: pr * 2, height: pr * 2))
            }
            // Tiny cream knot bow at top of cords
            RGBA.hex(0xFAF6EC).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -2.2, y: -1.8, width: 4.4, height: 3.2))
            ctx.restoreGState()

        case .goldBellCollar:
            // 4. 金铃铛红项圈: Crisp vermilion-red collar strap (#C92A2A) + gleaming 3D golden jingle bell!
            let strapW = neckHalfW * 0.94
            let strap = CGMutablePath()
            strap.move(to: CGPoint(x: -strapW, y: -8.6))
            strap.addQuadCurve(to: CGPoint(x: strapW, y: -8.6), control: CGPoint(x: 0, y: 5.2))

            RGBA.hex(0x821313, 0.92).setStroke(in: ctx)
            ctx.setLineWidth(7.2)
            ctx.addPath(strap)
            ctx.strokePath()

            RGBA.hex(0xC92A2A).setStroke(in: ctx)
            ctx.setLineWidth(5.2)
            ctx.addPath(strap)
            ctx.strokePath()

            RGBA.hex(0xEC5B5B, 0.65).setStroke(in: ctx)
            ctx.setLineWidth(1.4)
            ctx.move(to: CGPoint(x: -strapW * 0.88, y: -8.8))
            ctx.addQuadCurve(to: CGPoint(x: strapW * 0.88, y: -8.8), control: CGPoint(x: 0, y: 3.6))
            ctx.strokePath()

            // Gleaming 3D golden jingle bell centered under chin, swinging with sway & jiggle!
            ctx.saveGState()
            ctx.translateBy(x: 0, y: 0.2)
            ctx.rotate(by: sway * 1.65)

            // Golden top suspension loop
            RGBA.hex(0xD99B26).setStroke(in: ctx)
            ctx.setLineWidth(1.8)
            ctx.strokeEllipse(in: CGRect(x: -2.2, y: -1.2, width: 4.4, height: 4.0))

            let bellR: CGFloat = 7.4
            let bellCenter = CGPoint(x: 0, y: 8.4)
            let bellRect = CGRect(x: bellCenter.x - bellR, y: bellCenter.y - bellR, width: bellR * 2.0, height: bellR * 2.0)

            RGBA(0.08, 0.05, 0.02, 0.24).setFill(in: ctx)
            ctx.fillEllipse(in: bellRect.offsetBy(dx: 0, dy: 1.6))

            ctx.saveGState()
            ctx.addEllipse(in: bellRect)
            ctx.clip()
            if let grad = goldBellGradient {
                ctx.drawRadialGradient(
                    grad,
                    startCenter: CGPoint(x: -2.6, y: bellCenter.y - 2.8),
                    startRadius: 0.5,
                    endCenter: bellCenter,
                    endRadius: bellR * 1.15,
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
            } else {
                RGBA.hex(0xFFE066).setFill(in: ctx)
                ctx.fill(bellRect)
            }
            ctx.restoreGState()

            // Raised equatorial gold band across middle of bell
            let eqBand = CGMutablePath()
            eqBand.move(to: CGPoint(x: -bellR - 0.5, y: bellCenter.y - 0.8))
            eqBand.addQuadCurve(to: CGPoint(x: bellR + 0.5, y: bellCenter.y - 0.8), control: CGPoint(x: 0, y: bellCenter.y + 1.4))
            RGBA.hex(0x8A5608, 0.88).setStroke(in: ctx)
            ctx.setLineWidth(2.6)
            ctx.addPath(eqBand)
            ctx.strokePath()
            RGBA.hex(0xFFEA8A).setStroke(in: ctx)
            ctx.setLineWidth(1.3)
            ctx.addPath(eqBand)
            ctx.strokePath()

            RGBA.hex(0x8A5608, 0.92).setStroke(in: ctx)
            ctx.setLineWidth(1.1)
            ctx.strokeEllipse(in: bellRect)

            // Dark horizontal jingle slot + round center hole!
            RGBA.hex(0x2B1B08, 0.92).setStroke(in: ctx)
            ctx.setLineWidth(1.55)
            ctx.move(to: CGPoint(x: -3.8, y: bellCenter.y + 3.6))
            ctx.addLine(to: CGPoint(x:  3.8, y: bellCenter.y + 3.6))
            ctx.strokePath()
            RGBA.hex(0x2B1B08, 0.95).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -1.65, y: bellCenter.y + 2.0, width: 3.3, height: 3.2))

            ctx.restoreGState()

        case .pearlFlowerCollar:
            // 5. 小雏菊珍珠项圈: Lustrous 3D cream-pearl necklace + sweet white & gold daisy charm!
            let spanW = neckHalfW * 0.93
            let pearlCount = 11
            for i in 0..<pearlCount {
                let u = CGFloat(i) / CGFloat(pearlCount - 1)
                let px = -spanW + u * (spanW * 2.0)
                let mid = 1.0 - pow((u - 0.5) * 2.0, 2)
                let py = -8.4 + mid * 9.8
                let pr: CGFloat = 3.1 + mid * 0.75
                let pRect = CGRect(x: px - pr, y: py - pr, width: pr * 2.0, height: pr * 2.0)

                RGBA(0.10, 0.09, 0.08, 0.16).setFill(in: ctx)
                ctx.fillEllipse(in: pRect.offsetBy(dx: 0, dy: 1.0))

                RGBA.hex(0xFAF8F4).setFill(in: ctx)
                ctx.fillEllipse(in: pRect)
                RGBA.hex(0xC7BFB2, 0.88).setStroke(in: ctx)
                ctx.setLineWidth(0.85)
                ctx.strokeEllipse(in: pRect)
                RGBA.white.setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: px - pr * 0.45, y: py - pr * 0.50, width: pr * 0.58, height: pr * 0.50))
            }

            // Blooming white & sunny-gold daisy charm centered under chin!
            ctx.saveGState()
            ctx.translateBy(x: 0, y: 5.6 + jiggleY * 0.25)
            ctx.rotate(by: sway * 0.9)

            RGBA(0.08, 0.08, 0.09, 0.18).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -8.2, y: -6.8, width: 16.4, height: 16.4))

            let petals = 7
            for k in 0..<petals {
                let ang = CGFloat(k) * (.pi * 2.0 / CGFloat(petals)) - .pi * 0.5
                ctx.saveGState()
                ctx.rotate(by: ang)
                let petalRect = CGRect(x: -2.6, y: -8.4, width: 5.2, height: 6.8)
                RGBA.white.setFill(in: ctx)
                ctx.fillEllipse(in: petalRect)
                RGBA.hex(0xC6CFD9, 0.85).setStroke(in: ctx)
                ctx.setLineWidth(0.8)
                ctx.strokeEllipse(in: petalRect)
                ctx.restoreGState()
            }

            let coreR: CGFloat = 3.6
            RGBA.hex(0xFFD43B).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -coreR, y: -coreR, width: coreR * 2, height: coreR * 2))
            RGBA.hex(0xD98A00, 0.90).setStroke(in: ctx)
            ctx.setLineWidth(0.9)
            ctx.strokeEllipse(in: CGRect(x: -coreR, y: -coreR, width: coreR * 2, height: coreR * 2))
            RGBA.hex(0xFFF3BF, 0.85).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -1.6, y: -1.8, width: 1.6, height: 1.4))

            ctx.restoreGState()

        case .pinkBowtie:
            // 6. 粉色蝴蝶结: Soft rose-pink satin collar ribbon + plump symmetrical butterfly bow & notched tails!
            let strapW = neckHalfW * 0.94
            let ribbon = CGMutablePath()
            ribbon.move(to: CGPoint(x: -strapW, y: -8.6))
            ribbon.addQuadCurve(to: CGPoint(x: strapW, y: -8.6), control: CGPoint(x: 0, y: 4.8))

            RGBA.hex(0xBD4F6E, 0.90).setStroke(in: ctx)
            ctx.setLineWidth(6.2)
            ctx.addPath(ribbon)
            ctx.strokePath()

            RGBA.hex(0xF48BA6).setStroke(in: ctx)
            ctx.setLineWidth(4.4)
            ctx.addPath(ribbon)
            ctx.strokePath()

            ctx.saveGState()
            ctx.translateBy(x: 0, y: 2.2 + jiggleY * 0.22)
            ctx.rotate(by: sway * 0.85)

            // Two cute V-notched ribbon tails fluttering underneath
            for sign: CGFloat in [-1, 1] {
                let tail = CGMutablePath()
                tail.move(to: CGPoint(x: sign * 1.2, y: 1.0))
                tail.addLine(to: CGPoint(x: sign * 9.8, y: 12.8 * tailScaleY))
                tail.addLine(to: CGPoint(x: sign * 6.4, y: 10.6 * tailScaleY))
                tail.addLine(to: CGPoint(x: sign * 4.2, y: 13.6 * tailScaleY))
                tail.addLine(to: CGPoint(x: sign * 0.2, y: 3.5))
                tail.closeSubpath()

                RGBA.hex(0xF0809E).setFill(in: ctx)
                ctx.addPath(tail)
                ctx.fillPath()
                RGBA.hex(0xC25270, 0.90).setStroke(in: ctx)
                ctx.setLineWidth(0.95)
                ctx.addPath(tail)
                ctx.strokePath()
            }

            // Plump symmetrical butterfly bow wings (#FF9EB5 fill, #E06C88 pleats & border)
            for sign: CGFloat in [-1, 1] {
                let wing = CGMutablePath()
                wing.move(to: CGPoint(x: sign * 1.8, y: -1.4))
                wing.addCurve(
                    to: CGPoint(x: sign * 14.8, y: -5.4),
                    control1: CGPoint(x: sign * 6.5, y: -7.2),
                    control2: CGPoint(x: sign * 13.8, y: -8.4)
                )
                wing.addQuadCurve(
                    to: CGPoint(x: sign * 14.6, y: 5.4),
                    control: CGPoint(x: sign * 16.8, y: 0.0)
                )
                wing.addCurve(
                    to: CGPoint(x: sign * 1.8, y: 1.8),
                    control1: CGPoint(x: sign * 13.4, y: 8.2),
                    control2: CGPoint(x: sign * 6.5, y: 6.6)
                )
                wing.closeSubpath()

                RGBA.hex(0xFF9EB5).setFill(in: ctx)
                ctx.addPath(wing)
                ctx.fillPath()

                // Satin upper sheen
                RGBA.hex(0xFFD6E0, 0.65).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: sign * 8.6 - 3.6, y: -4.4, width: 7.2, height: 2.8))

                RGBA.hex(0xD95F7D, 0.92).setStroke(in: ctx)
                ctx.setLineWidth(1.1)
                ctx.addPath(wing)
                ctx.strokePath()

                // Inner satin pleat creases (#E06C88)
                RGBA.hex(0xE06C88, 0.88).setStroke(in: ctx)
                ctx.setLineWidth(1.05)
                ctx.move(to: CGPoint(x: sign * 3.4, y: -0.6))
                ctx.addQuadCurve(to: CGPoint(x: sign * 9.8, y: -2.0), control: CGPoint(x: sign * 6.6, y: -1.8))
                ctx.move(to: CGPoint(x: sign * 3.4, y: 0.9))
                ctx.addQuadCurve(to: CGPoint(x: sign * 9.6, y: 2.2), control: CGPoint(x: sign * 6.6, y: 2.0))
                ctx.strokePath()
            }

            // Pillowy center bow knot (#E06C88 / #FF8CA7)
            let knotRect = CGRect(x: -3.8, y: -3.6, width: 7.6, height: 7.4)
            let knotPath = CGPath(roundedRect: knotRect, cornerWidth: 2.8, cornerHeight: 2.8, transform: nil)
            RGBA.hex(0xE06C88).setFill(in: ctx)
            ctx.addPath(knotPath)
            ctx.fillPath()
            RGBA.hex(0xFFBACB, 0.55).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -2.0, y: -2.4, width: 4.0, height: 2.0))
            RGBA.hex(0xB54562, 0.92).setStroke(in: ctx)
            ctx.setLineWidth(1.0)
            ctx.addPath(knotPath)
            ctx.strokePath()

            ctx.restoreGState()

        case .hollyBellCollar:
            // 7. 圣诞铃铛项圈: Braided forest-green & crimson collar strap + twin scalloped emerald holly leaves & ruby berries + swinging 3D golden sleigh bell!
            let strapW = neckHalfW * 0.94
            let strap = CGMutablePath()
            strap.move(to: CGPoint(x: -strapW, y: -8.6))
            strap.addQuadCurve(to: CGPoint(x: strapW, y: -8.6), control: CGPoint(x: 0, y: 5.2))

            // Deep pine backing outline + forest-green collar base
            RGBA.hex(0x0E2B1B, 0.94).setStroke(in: ctx)
            ctx.setLineWidth(7.6)
            ctx.addPath(strap)
            ctx.strokePath()

            RGBA.hex(0x1E5E3A).setStroke(in: ctx)
            ctx.setLineWidth(5.4)
            ctx.addPath(strap)
            ctx.strokePath()

            // Braided crimson & champagne-gold diagonal twist segments along the collar curve
            let braidSegs = 12
            for i in 0..<braidSegs {
                let u0 = CGFloat(i) / CGFloat(braidSegs)
                let u1 = CGFloat(i + 1) / CGFloat(braidSegs)
                let uMid = (u0 + u1) * 0.5
                func qPt(_ u: CGFloat) -> CGPoint {
                    let inv = 1.0 - u
                    let x = inv * inv * (-strapW) + u * u * strapW
                    let y = inv * inv * (-8.6) + 2.0 * inv * u * 5.2 + u * u * (-8.6)
                    return CGPoint(x: x, y: y)
                }
                let pA = qPt(u0 + 0.015)
                let pB = qPt(u1 - 0.015)
                if i % 2 == 0 {
                    RGBA.hex(0xC9242E, 0.96).setStroke(in: ctx)
                    ctx.setLineWidth(3.6)
                    ctx.move(to: CGPoint(x: pA.x, y: pA.y - 0.8))
                    ctx.addLine(to: CGPoint(x: pB.x, y: pB.y + 0.8))
                    ctx.strokePath()
                } else {
                    RGBA.hex(0x328255, 0.78).setStroke(in: ctx)
                    ctx.setLineWidth(2.6)
                    ctx.move(to: CGPoint(x: pA.x, y: pA.y - 0.7))
                    ctx.addLine(to: CGPoint(x: pB.x, y: pB.y + 0.7))
                    ctx.strokePath()
                }
                // Delicate champagne-gold twist thread glint at segment joints
                let pM = qPt(uMid)
                RGBA.hex(0xE8C66A, 0.72).setStroke(in: ctx)
                ctx.setLineWidth(0.95)
                ctx.move(to: CGPoint(x: pM.x - 1.2, y: pM.y - 1.5))
                ctx.addLine(to: CGPoint(x: pM.x + 1.2, y: pM.y + 1.5))
                ctx.strokePath()
            }

            // Gleaming 3D golden sleigh bell hanging below holly clasp, swinging with sway & jiggleY!
            ctx.saveGState()
            ctx.translateBy(x: 0, y: 1.0 + jiggleY * 0.25)
            ctx.rotate(by: sway * 1.65)

            // Golden top suspension loop
            RGBA.hex(0xD69922).setStroke(in: ctx)
            ctx.setLineWidth(1.8)
            ctx.strokeEllipse(in: CGRect(x: -2.2, y: -1.0, width: 4.4, height: 4.0))

            let bellR: CGFloat = 7.6
            let bellCenter = CGPoint(x: 0, y: 8.8)
            let bellRect = CGRect(x: bellCenter.x - bellR, y: bellCenter.y - bellR, width: bellR * 2.0, height: bellR * 2.0)

            RGBA(0.08, 0.05, 0.02, 0.24).setFill(in: ctx)
            ctx.fillEllipse(in: bellRect.offsetBy(dx: 0, dy: 1.6))

            ctx.saveGState()
            ctx.addEllipse(in: bellRect)
            ctx.clip()
            if let grad = hollyBellGradient {
                ctx.drawRadialGradient(
                    grad,
                    startCenter: CGPoint(x: -2.8, y: bellCenter.y - 3.0),
                    startRadius: 0.4,
                    endCenter: bellCenter,
                    endRadius: bellR * 1.18,
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
            } else {
                RGBA.hex(0xF7C948).setFill(in: ctx)
                ctx.fill(bellRect)
            }
            ctx.restoreGState()

            // Raised equatorial gold band across middle of sleigh bell
            let eqBand = CGMutablePath()
            eqBand.move(to: CGPoint(x: -bellR - 0.5, y: bellCenter.y - 0.8))
            eqBand.addQuadCurve(to: CGPoint(x: bellR + 0.5, y: bellCenter.y - 0.8), control: CGPoint(x: 0, y: bellCenter.y + 1.5))
            RGBA.hex(0x875208, 0.88).setStroke(in: ctx)
            ctx.setLineWidth(2.6)
            ctx.addPath(eqBand)
            ctx.strokePath()
            RGBA.hex(0xFFF0A6).setStroke(in: ctx)
            ctx.setLineWidth(1.3)
            ctx.addPath(eqBand)
            ctx.strokePath()

            RGBA.hex(0x875208, 0.92).setStroke(in: ctx)
            ctx.setLineWidth(1.1)
            ctx.strokeEllipse(in: bellRect)

            // Crisp specular sparkle on upper-left dome
            RGBA.white.withAlpha(0.86).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -4.2, y: bellCenter.y - 4.8, width: 2.8, height: 2.0))

            // Dark horizontal acoustic slit + round bottom jingle hole
            RGBA.hex(0x2B1B08, 0.94).setStroke(in: ctx)
            ctx.setLineWidth(1.55)
            ctx.move(to: CGPoint(x: -3.9, y: bellCenter.y + 3.7))
            ctx.addLine(to: CGPoint(x: 3.9, y: bellCenter.y + 3.7))
            ctx.strokePath()
            RGBA.hex(0x2B1B08, 0.96).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -1.7, y: bellCenter.y + 2.0, width: 3.4, height: 3.4))
            ctx.restoreGState()

            // Central twin scalloped emerald holly leaves (#2B7A4B) + twin ruby berries (#D92638) perched at the clasp
            let claspY: CGFloat = -0.4
            for sign: CGFloat in [-1, 1] {
                ctx.saveGState()
                ctx.translateBy(x: 0, y: claspY)
                ctx.scaleBy(x: sign, y: 1.0)
                ctx.rotate(by: 0.14)

                let leaf = CGMutablePath()
                leaf.move(to: CGPoint(x: 0, y: 0))
                leaf.addQuadCurve(to: CGPoint(x: 5.0, y: -3.2), control: CGPoint(x: 2.2, y: -3.0))
                leaf.addQuadCurve(to: CGPoint(x: 11.2, y: -1.2), control: CGPoint(x: 8.0, y: -3.6))
                leaf.addQuadCurve(to: CGPoint(x: 7.2, y: 2.8), control: CGPoint(x: 9.8, y: 1.6))
                leaf.addQuadCurve(to: CGPoint(x: 0, y: 0), control: CGPoint(x: 3.8, y: 3.4))
                leaf.closeSubpath()

                RGBA.hex(0x2B7A4B).setFill(in: ctx)
                ctx.addPath(leaf)
                ctx.fillPath()
                RGBA.hex(0x164A2B, 0.92).setStroke(in: ctx)
                ctx.setLineWidth(0.95)
                ctx.addPath(leaf)
                ctx.strokePath()

                RGBA.hex(0x63BD86, 0.72).setStroke(in: ctx)
                ctx.setLineWidth(0.85)
                ctx.move(to: CGPoint(x: 1.0, y: 0))
                ctx.addLine(to: CGPoint(x: 8.6, y: -0.6))
                ctx.strokePath()
                ctx.restoreGState()
            }
            for (bx, by): (CGFloat, CGFloat) in [(-2.2, claspY + 0.5), (2.2, claspY + 0.5)] {
                let br: CGFloat = 2.55
                let bRect = CGRect(x: bx - br, y: by - br, width: br * 2.0, height: br * 2.0)
                RGBA.hex(0xD92638).setFill(in: ctx)
                ctx.fillEllipse(in: bRect)
                RGBA.hex(0x82101B, 0.92).setStroke(in: ctx)
                ctx.setLineWidth(0.85)
                ctx.strokeEllipse(in: bRect)
                RGBA.white.withAlpha(0.88).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: bx - 1.0, y: by - 1.1, width: 1.35, height: 1.15))
            }

        case .nordicSweaterBib:
            // 8. 北欧毛衣披肩: Chunky knitted crimson shoulder sweater collar/capelet (#BA232E + #8A151E ribbed hem) with cream-white Nordic Fair-Isle diamonds & mini 6-point snowflakes (#FAF6EE)!
            let topW = neckHalfW * 0.94
            let hemW = neckHalfW * 1.02
            let capeH: CGFloat = 23.5 * tailScaleY
            let sideDropY: CGFloat = -7.8 + capeH * 0.52
            let centerHemY: CGFloat = 2.4 + capeH * 0.86

            ctx.saveGState()
            ctx.rotate(by: sway * 0.24)

            // Draped knitted capelet silhouette scaled cleanly by neckHalfW & tailScaleY
            let cape = CGMutablePath()
            cape.move(to: CGPoint(x: -topW, y: -8.6))
            cape.addQuadCurve(to: CGPoint(x: topW, y: -8.6), control: CGPoint(x: 0, y: 2.2))
            cape.addCurve(
                to: CGPoint(x: hemW, y: sideDropY),
                control1: CGPoint(x: topW + 2.8, y: -3.2),
                control2: CGPoint(x: hemW + 2.0, y: sideDropY - 4.6)
            )
            cape.addCurve(
                to: CGPoint(x: 0, y: centerHemY),
                control1: CGPoint(x: hemW * 0.68, y: centerHemY - 1.2),
                control2: CGPoint(x: hemW * 0.30, y: centerHemY + 1.2)
            )
            cape.addCurve(
                to: CGPoint(x: -hemW, y: sideDropY),
                control1: CGPoint(x: -hemW * 0.30, y: centerHemY + 1.2),
                control2: CGPoint(x: -hemW * 0.68, y: centerHemY - 1.2)
            )
            cape.addCurve(
                to: CGPoint(x: -topW, y: -8.6),
                control1: CGPoint(x: -(hemW + 2.0), y: sideDropY - 4.6),
                control2: CGPoint(x: -(topW + 2.8), y: -3.2)
            )
            cape.closeSubpath()

            // Soft cozy shadow onto chest fur
            ctx.saveGState()
            ctx.translateBy(x: 0, y: 2.0)
            RGBA(0.08, 0.02, 0.02, 0.22).setFill(in: ctx)
            ctx.addPath(cape)
            ctx.fillPath()
            ctx.restoreGState()

            // Crimson knit body (#BA232E) with clipped Nordic Fair-Isle geometry & ribbed hem (#8A151E)
            RGBA.hex(0xBA232E).setFill(in: ctx)
            ctx.addPath(cape)
            ctx.fillPath()

            ctx.saveGState()
            ctx.addPath(cape)
            ctx.clip()

            // Subtle upper-chest knit warmth highlight & lower drape shadow
            RGBA.hex(0xD93842, 0.34).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -topW * 0.72, y: -4.2, width: topW * 1.44, height: capeH * 0.62))

            // Ribbed bottom hem band (#8A151E) hugging the lower edge
            let hemCurve = CGMutablePath()
            hemCurve.move(to: CGPoint(x: -(hemW + 2.0), y: sideDropY - 1.4))
            hemCurve.addQuadCurve(to: CGPoint(x: hemW + 2.0, y: sideDropY - 1.4), control: CGPoint(x: 0, y: centerHemY + 5.8))
            RGBA.hex(0x8A151E, 0.94).setStroke(in: ctx)
            ctx.setLineWidth(5.8 * tailScaleY)
            ctx.addPath(hemCurve)
            ctx.strokePath()

            // Vertical ribbed knit stitch grooves along the bottom hem
            RGBA.hex(0x630D14, 0.72).setStroke(in: ctx)
            ctx.setLineWidth(1.05)
            let ribCount = 13
            for i in 0...ribCount {
                let u = CGFloat(i) / CGFloat(ribCount)
                let rx = -hemW + u * (hemW * 2.0)
                let mid = 1.0 - pow((u - 0.5) * 2.0, 2)
                let ry = sideDropY + mid * (centerHemY - sideDropY) - 1.8 * tailScaleY
                ctx.move(to: CGPoint(x: rx, y: ry - 2.6 * tailScaleY))
                ctx.addLine(to: CGPoint(x: rx, y: ry + 2.8 * tailScaleY))
            }
            ctx.strokePath()

            // Pine-green Nordic divider stitch line right above the ribbed hem
            RGBA.hex(0x1E5A38, 0.92).setStroke(in: ctx)
            ctx.setLineWidth(1.45)
            ctx.move(to: CGPoint(x: -(hemW + 1.0), y: sideDropY - 4.6 * tailScaleY))
            ctx.addQuadCurve(
                to: CGPoint(x: hemW + 1.0, y: sideDropY - 4.6 * tailScaleY),
                control: CGPoint(x: 0, y: centerHemY + 0.8 * tailScaleY)
            )
            ctx.strokePath()

            // Crisp cream-white (#FAF6EE) Nordic Fair-Isle motif band: alternating mini 6-point snowflakes & geometric diamonds!
            let motifCount = 5
            let motifSpan = topW * 0.78
            for i in 0..<motifCount {
                let u = CGFloat(i) / CGFloat(motifCount - 1)
                let mx = -motifSpan + u * (motifSpan * 2.0)
                let arch = 1.0 - pow((u - 0.5) * 2.0, 2)
                let my = -1.2 + arch * (10.4 * tailScaleY) + (capeH * 0.14)

                if i % 2 == 0 {
                    // Mini 6-point Nordic Fair-Isle snowflake (#FAF6EE)
                    let sr: CGFloat = 3.6 * min(1.0, 0.75 + 0.25 * tailScaleY)
                    RGBA.hex(0xFAF6EE, 0.96).setStroke(in: ctx)
                    ctx.setLineWidth(1.1)
                    for arm in 0..<3 {
                        let a = CGFloat(arm) * (.pi / 3.0)
                        let dx = cos(a) * sr
                        let dy = sin(a) * sr
                        ctx.move(to: CGPoint(x: mx - dx, y: my - dy))
                        ctx.addLine(to: CGPoint(x: mx + dx, y: my + dy))
                    }
                    ctx.strokePath()
                    RGBA.hex(0xFAF6EE).setFill(in: ctx)
                    ctx.fillEllipse(in: CGRect(x: mx - 1.1, y: my - 1.1, width: 2.2, height: 2.2))
                } else {
                    // Geometric cream Nordic Fair-Isle diamond with pine-green knit center dot
                    let dw: CGFloat = 3.5
                    let dh: CGFloat = 3.9 * min(1.0, 0.75 + 0.25 * tailScaleY)
                    let diamond = CGMutablePath()
                    diamond.move(to: CGPoint(x: mx, y: my - dh))
                    diamond.addLine(to: CGPoint(x: mx + dw, y: my))
                    diamond.addLine(to: CGPoint(x: mx, y: my + dh))
                    diamond.addLine(to: CGPoint(x: mx - dw, y: my))
                    diamond.closeSubpath()
                    RGBA.hex(0xFAF6EE, 0.96).setFill(in: ctx)
                    ctx.addPath(diamond)
                    ctx.fillPath()

                    RGBA.hex(0x1E5A38, 0.92).setFill(in: ctx)
                    ctx.fillEllipse(in: CGRect(x: mx - 1.0, y: my - 1.0, width: 2.0, height: 2.0))
                }
            }

            // Tiny cream-white knitted chevron/seed dots curving near upper neckline
            RGBA.hex(0xFAF6EE, 0.88).setFill(in: ctx)
            let dotCount = 9
            for i in 0..<dotCount {
                let u = CGFloat(i) / CGFloat(dotCount - 1)
                let dx = -(topW * 0.84) + u * (topW * 1.68)
                let arch = 1.0 - pow((u - 0.5) * 2.0, 2)
                let dy = -5.6 + arch * 9.8
                ctx.fillEllipse(in: CGRect(x: dx - 1.05, y: dy - 1.05, width: 2.1, height: 2.1))
            }

            ctx.restoreGState()

            // Crisp deep-crimson outer capelet border (#8A151E)
            RGBA.hex(0x8A151E, 0.94).setStroke(in: ctx)
            ctx.setLineWidth(1.25)
            ctx.addPath(cape)
            ctx.strokePath()

            // Chunky folded knitted collar roll hugging the neck cleanly under the chin
            let collarRoll = CGMutablePath()
            collarRoll.move(to: CGPoint(x: -(topW + 0.8), y: -9.4))
            collarRoll.addQuadCurve(to: CGPoint(x: topW + 0.8, y: -9.4), control: CGPoint(x: 0, y: 2.4))
            collarRoll.addQuadCurve(to: CGPoint(x: topW + 1.6, y: -3.6), control: CGPoint(x: topW + 2.8, y: -6.5))
            collarRoll.addQuadCurve(to: CGPoint(x: -(topW + 1.6), y: -3.6), control: CGPoint(x: 0, y: 9.2))
            collarRoll.addQuadCurve(to: CGPoint(x: -(topW + 0.8), y: -9.4), control: CGPoint(x: -(topW + 2.8), y: -6.5))
            collarRoll.closeSubpath()

            RGBA.hex(0xBA232E).setFill(in: ctx)
            ctx.addPath(collarRoll)
            ctx.fillPath()

            ctx.saveGState()
            ctx.addPath(collarRoll)
            ctx.clip()
            RGBA.hex(0xDF424D, 0.45).setStroke(in: ctx)
            ctx.setLineWidth(1.8)
            ctx.move(to: CGPoint(x: -topW, y: -8.0))
            ctx.addQuadCurve(to: CGPoint(x: topW, y: -8.0), control: CGPoint(x: 0, y: 3.4))
            ctx.strokePath()

            // Ribbed turtleneck knit pleats
            RGBA.hex(0x8A151E, 0.72).setStroke(in: ctx)
            ctx.setLineWidth(1.1)
            for k in -5...5 {
                let u = CGFloat(k) / 5.5
                let rx = u * topW * 0.92
                let arch = 1.0 - u * u
                let ryTop = -8.8 + arch * 6.4
                ctx.move(to: CGPoint(x: rx, y: ryTop))
                ctx.addLine(to: CGPoint(x: rx, y: ryTop + 5.8))
            }
            ctx.strokePath()
            ctx.restoreGState()

            RGBA.hex(0x8A151E, 0.94).setStroke(in: ctx)
            ctx.setLineWidth(1.15)
            ctx.addPath(collarRoll)
            ctx.strokePath()

            ctx.restoreGState()
        }

        ctx.restoreGState()
    }

    private static func drawSoloYarnBall(in ctx: CGContext, physics: CatPhysics) {
        let alpha = soloPropAlpha(progress: physics.soloPlayProgress, fadeIn: 0.10, fadeOut: 0.12)
        guard alpha > 0.005 else { return }

        let pos = physics.yarnBallPos
        let r: CGFloat = 13.5
        let popScale: CGFloat = 0.84 + 0.16 * alpha
        let lift = max(0, 254.0 - pos.y)

        ctx.saveGState()
        ctx.setAlpha(alpha)

        // 1. Soft drop shadow underneath on the keyboard
        let shadowScale = max(0.55, 1.0 - lift / 36.0) * popScale
        let shadowY: CGFloat = 266.5
        let outerShadowRect = CGRect(
            x: pos.x - r * 1.12 * shadowScale,
            y: shadowY - 4.4 * shadowScale,
            width: r * 2.24 * shadowScale,
            height: 8.8 * shadowScale
        )
        RGBA(0.05, 0.04, 0.06, 0.18 * shadowScale).setFill(in: ctx)
        ctx.fillEllipse(in: outerShadowRect)

        let innerShadowRect = CGRect(
            x: pos.x - r * 0.72 * shadowScale,
            y: shadowY - 2.5 * shadowScale,
            width: r * 1.44 * shadowScale,
            height: 5.0 * shadowScale
        )
        RGBA(0.05, 0.04, 0.06, 0.22 * shadowScale).setFill(in: ctx)
        ctx.fillEllipse(in: innerShadowRect)

        // 2. Playful trailing loose yarn thread curving gracefully behind the ball
        let t = physics.soloPlayElapsed
        let trailDir = -cos(t * 2.55) // Smoothly trails opposite to horizontal rolling velocity
        let wave = sin(t * 7.2) * 3.2
        let tailStart = CGPoint(x: pos.x + trailDir * 6.5 * popScale, y: pos.y + r * 0.62 * popScale)
        let tailCtrl1 = CGPoint(x: pos.x + trailDir * 17.5 * popScale, y: pos.y + (r * 0.95 + wave) * popScale)
        let tailCtrl2 = CGPoint(x: pos.x + trailDir * 23.0 * popScale, y: pos.y + (r * 0.35 - wave * 0.85) * popScale)
        let tailEnd   = CGPoint(x: pos.x + trailDir * 30.5 * popScale, y: pos.y + (r * 0.78 + wave * 0.5) * popScale)

        let threadPath = CGMutablePath()
        threadPath.move(to: tailStart)
        threadPath.addCurve(to: tailEnd, control1: tailCtrl1, control2: tailCtrl2)

        let isFestiveYarn = CatSettings.shared.effectiveChristmasActive

        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        (isFestiveYarn ? RGBA.hex(0x7E121B, 0.58) : RGBA.hex(0xC8564D, 0.55)).setStroke(in: ctx)
        ctx.setLineWidth(3.1 * popScale)
        ctx.addPath(threadPath)
        ctx.strokePath()

        (isFestiveYarn ? RGBA.hex(0xC9242E, 0.96) : RGBA.hex(0xF27D72, 0.96)).setStroke(in: ctx)
        ctx.setLineWidth(2.1 * popScale)
        ctx.addPath(threadPath)
        ctx.strokePath()

        (isFestiveYarn ? RGBA.hex(0xF48A90, 0.66) : RGBA.hex(0xFFB3A7, 0.68)).setStroke(in: ctx)
        ctx.setLineWidth(0.85 * popScale)
        ctx.addPath(threadPath)
        ctx.strokePath()

        // 3. Rich coral-pink (or Christmas crimson-and-pine!) sphere with rotated crossing yarn-strand bundles
        ctx.saveGState()
        ctx.translateBy(x: pos.x, y: pos.y)
        ctx.scaleBy(x: popScale, y: popScale)

        let ballRect = CGRect(x: -r, y: -r, width: r * 2.0, height: r * 2.0)
        let ballPath = CGPath(ellipseIn: ballRect, transform: nil)

        ctx.saveGState()
        ctx.addPath(ballPath)
        ctx.clip()

        if let grad = isFestiveYarn ? festiveYarnBallGradient : yarnBallGradient {
            ctx.drawRadialGradient(
                grad,
                startCenter: CGPoint(x: -r * 0.34, y: -r * 0.36),
                startRadius: 0.6,
                endCenter: CGPoint(x: r * 0.14, y: r * 0.16),
                endRadius: r * 1.18,
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        } else {
            (isFestiveYarn ? RGBA.hex(0xC9242E) : RGBA.hex(0xF27D72)).setFill(in: ctx)
            ctx.fill(ballRect)
        }

        // Rotated yarn-strand curves in 3 crossing bundles so the ball visibly rolls
        ctx.saveGState()
        ctx.rotate(by: physics.yarnBallSpin)
        ctx.setLineCap(.round)
        let bundleAngles: [CGFloat] = [0.22, 1.28, 2.34]
        let strandOffsets: [CGFloat] = [-5.2, 0.0, 5.2]
        for (bIdx, angle) in bundleAngles.enumerated() {
            ctx.saveGState()
            ctx.rotate(by: angle)
            let isPineStripeBundle = isFestiveYarn && (bIdx != 0)
            for (sIdx, offset) in strandOffsets.enumerated() {
                let strand = CGMutablePath()
                strand.move(to: CGPoint(x: -r * 1.18, y: offset - 2.4))
                strand.addQuadCurve(
                    to: CGPoint(x: r * 1.18, y: offset + 2.4),
                    control: CGPoint(x: 0, y: offset + 5.0)
                )
                let usePine = isPineStripeBundle && (sIdx == 1 || bIdx == 1)
                let strandStroke = isFestiveYarn
                    ? (usePine ? RGBA.hex(0x1E683E, 0.86) : RGBA.hex(0x88141D, 0.52))
                    : RGBA.hex(0xB8473F, 0.48)
                strandStroke.setStroke(in: ctx)
                ctx.setLineWidth(usePine ? 2.45 : 2.15)
                ctx.addPath(strand)
                ctx.strokePath()

                let highlight = CGMutablePath()
                highlight.move(to: CGPoint(x: -r * 1.18, y: offset - 3.1))
                highlight.addQuadCurve(
                    to: CGPoint(x: r * 1.18, y: offset + 1.7),
                    control: CGPoint(x: 0, y: offset + 4.2)
                )
                let hiStroke = isFestiveYarn
                    ? (usePine ? RGBA.hex(0x52B57A, 0.64) : RGBA.hex(0xF58A90, 0.56))
                    : RGBA.hex(0xFFD0C7, 0.56)
                hiStroke.setStroke(in: ctx)
                ctx.setLineWidth(0.95)
                ctx.addPath(highlight)
                ctx.strokePath()
            }
            ctx.restoreGState()
        }
        ctx.restoreGState()

        // Anchored upper-left soft sheen so 3D lighting stays consistent as yarn spins
        (isFestiveYarn ? RGBA.hex(0xFFD6D9, 0.30) : RGBA.hex(0xFFE4DE, 0.30)).setFill(in: ctx)
        ctx.fillEllipse(in: CGRect(x: -r * 0.68, y: -r * 0.72, width: r * 0.76, height: r * 0.46))

        ctx.restoreGState()

        // Crisp deeper rim outline
        (isFestiveYarn ? RGBA.hex(0x7A1018, 0.86) : RGBA.hex(0xC8564D, 0.80)).setStroke(in: ctx)
        ctx.setLineWidth(1.15)
        ctx.addPath(ballPath)
        ctx.strokePath()

        ctx.restoreGState()
        ctx.restoreGState()
    }

    private static func drawSoloButterfly(in ctx: CGContext, physics: CatPhysics) {
        let alpha = soloPropAlpha(progress: physics.soloPlayProgress, fadeIn: 0.10, fadeOut: 0.12)
        guard alpha > 0.005 else { return }

        let pos = physics.butterflyPos
        let t = physics.soloPlayElapsed
        let popScale: CGFloat = 0.80 + 0.20 * alpha

        ctx.saveGState()
        ctx.setAlpha(alpha)

        // 1. Subtle dotted flutter trail along recent figure-8 trajectory
        let centerX = pos.x - sin(t * 2.6) * 54.0
        for i in 1...6 {
            let pastT = t - CGFloat(i) * 0.068
            guard pastT > 0 else { continue }
            let tx = centerX + sin(pastT * 2.6) * 54.0
            let ty = 74.0 + sin(pastT * 5.2) * 14.0
            let frac = 1.0 - CGFloat(i) / 7.0
            let dotR: CGFloat = 0.9 + frac * 1.45
            let dotColor = (i % 2 == 1)
                ? RGBA.hex(0x9AD4FF, 0.56 * frac)
                : RGBA.hex(0xFFE27A, 0.54 * frac)
            dotColor.setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: tx - dotR, y: ty - dotR, width: dotR * 2.0, height: dotR * 2.0))
        }

        // 2. Delicate pastel vector butterfly with flapping wings
        let vx = cos(t * 2.6) * 54.0 * 2.6
        let vy = cos(t * 5.2) * 14.0 * 5.2
        let bankAngle = max(-0.36, min(0.36, vx * 0.0022 + vy * 0.0010))
        let flap = abs(cos(physics.butterflyWingPhase))
        let wingScaleX: CGFloat = 0.24 + 0.76 * flap

        ctx.saveGState()
        ctx.translateBy(x: pos.x, y: pos.y)
        ctx.scaleBy(x: popScale, y: popScale)
        ctx.rotate(by: bankAngle)

        // Upper & lower wings (mirrored left & right)
        for side in [-1.0 as CGFloat, 1.0 as CGFloat] {
            ctx.saveGState()
            ctx.scaleBy(x: side * wingScaleX, y: 1.0)

            // Upper wing (soft sky-lavender)
            let upperWing = CGMutablePath()
            upperWing.move(to: CGPoint(x: 0.4, y: -1.4))
            upperWing.addCurve(
                to: CGPoint(x: 13.8, y: -6.8),
                control1: CGPoint(x: 4.5, y: -11.5),
                control2: CGPoint(x: 13.2, y: -12.6)
            )
            upperWing.addCurve(
                to: CGPoint(x: 0.4, y: 2.2),
                control1: CGPoint(x: 14.4, y: -1.0),
                control2: CGPoint(x: 7.4, y: 2.6)
            )
            upperWing.closeSubpath()

            ctx.saveGState()
            ctx.addPath(upperWing)
            ctx.clip()
            if let grad = butterflyUpperWingGradient {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: 13.5, y: -10.5),
                    end: CGPoint(x: 0.5, y: 2.0),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
            } else {
                RGBA.hex(0x9AD4FF, 0.95).setFill(in: ctx)
                ctx.fillPath()
            }
            // Warm-gold inner wing spot & pearly catchlight
            RGBA.hex(0xFFE27A, 0.80).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: 5.6, y: -7.2, width: 4.2, height: 3.4))
            RGBA.white.withAlpha(0.55).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: 9.8, y: -8.6, width: 1.9, height: 1.6))
            ctx.restoreGState()

            RGBA.hex(0x5B89BD, 0.58).setStroke(in: ctx)
            ctx.setLineWidth(0.85)
            ctx.addPath(upperWing)
            ctx.strokePath()

            // Lower wing (warm-gold)
            let lowerWing = CGMutablePath()
            lowerWing.move(to: CGPoint(x: 0.4, y: 1.4))
            lowerWing.addCurve(
                to: CGPoint(x: 9.8, y: 7.4),
                control1: CGPoint(x: 7.4, y: 1.6),
                control2: CGPoint(x: 11.4, y: 4.0)
            )
            lowerWing.addCurve(
                to: CGPoint(x: 0.4, y: 5.8),
                control1: CGPoint(x: 8.2, y: 10.8),
                control2: CGPoint(x: 2.6, y: 9.8)
            )
            lowerWing.closeSubpath()

            ctx.saveGState()
            ctx.addPath(lowerWing)
            ctx.clip()
            if let grad = butterflyLowerWingGradient {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: 1.0, y: 1.5),
                    end: CGPoint(x: 9.5, y: 9.5),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
            } else {
                RGBA.hex(0xFFE27A, 0.95).setFill(in: ctx)
                ctx.fillPath()
            }
            RGBA.hex(0x9AD4FF, 0.58).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: 4.0, y: 4.4, width: 3.0, height: 2.4))
            ctx.restoreGState()

            RGBA.hex(0xC2903A, 0.56).setStroke(in: ctx)
            ctx.setLineWidth(0.85)
            ctx.addPath(lowerWing)
            ctx.strokePath()

            ctx.restoreGState()
        }

        // Crisp dark body & tiny curling antennae
        let bodyColor = RGBA.hex(0x2B2538, 0.95)
        bodyColor.setFill(in: ctx)
        ctx.fillEllipse(in: CGRect(x: -1.35, y: -4.2, width: 2.7, height: 10.6))
        ctx.fillEllipse(in: CGRect(x: -1.65, y: -6.2, width: 3.3, height: 3.1))

        bodyColor.setStroke(in: ctx)
        ctx.setLineWidth(0.85)
        ctx.setLineCap(.round)
        for side in [-1.0 as CGFloat, 1.0 as CGFloat] {
            let antenna = CGMutablePath()
            antenna.move(to: CGPoint(x: side * 0.6, y: -5.6))
            antenna.addQuadCurve(
                to: CGPoint(x: side * 4.2, y: -10.2),
                control: CGPoint(x: side * 1.6, y: -9.4)
            )
            ctx.addPath(antenna)
            ctx.strokePath()
            ctx.fillEllipse(in: CGRect(x: side * 4.2 - 0.85, y: -10.2 - 0.85, width: 1.7, height: 1.7))
        }

        ctx.restoreGState()
        ctx.restoreGState()
    }

    // MARK: - Subtle Petting Sparkles & Sleep Z

    private static func drawSparkles(in ctx: CGContext, physics: CatPhysics, eyeTheme: EyeColorTheme, isFlipped: Bool) {
        let primaryRGBA = eyePrimaryRGBA(eyeTheme)
        for sp in physics.sparkles {
            let p = sp.age / sp.lifetime
            let alpha = sin(min(1.0, p) * .pi)
            ctx.saveGState()
            ctx.setAlpha(alpha * 0.85)
            if sp.isSleepZ {
                let zLine = cachedTextLine("z", styleID: 5)
                let zScale = (11.0 + p * 3.0) / 12.0
                primaryRGBA.setFill(in: ctx)
                ctx.translateBy(x: sp.position.x, y: sp.position.y)
                ctx.scaleBy(x: isFlipped ? -zScale : zScale, y: zScale)
                ctx.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
                ctx.textPosition = CGPoint(x: -zLine.width * 0.5, y: zLine.ascent)
                CTLineDraw(zLine.line, ctx)
            } else {
                // Tiny glowing chartreuse 4-point star
                let r: CGFloat = 3.5 + p * 1.5
                ctx.translateBy(x: sp.position.x, y: sp.position.y)
                primaryRGBA.setFill(in: ctx)
                let star = CGMutablePath()
                star.move(to: CGPoint(x: 0, y: -r))
                star.addQuadCurve(to: CGPoint(x: r, y: 0), control: CGPoint(x: 0.8, y: -0.8))
                star.addQuadCurve(to: CGPoint(x: 0, y: r), control: CGPoint(x: 0.8, y: 0.8))
                star.addQuadCurve(to: CGPoint(x: -r, y: 0), control: CGPoint(x: -0.8, y: 0.8))
                star.addQuadCurve(to: CGPoint(x: 0, y: -r), control: CGPoint(x: -0.8, y: -0.8))
                star.closeSubpath()
                ctx.addPath(star)
                ctx.fillPath()
            }
            ctx.restoreGState()
        }
    }

    // MARK: - Non-Intrusive Permission Pill

    private static func drawPermissionPill(in ctx: CGContext, text: String) {
        let r = permissionPillRect
        let path = CGPath(roundedRect: r, cornerWidth: 11, cornerHeight: 11, transform: nil)

        ctx.saveGState()
        ctx.setFillColor(red: 0.11, green: 0.11, blue: 0.13, alpha: 0.90)
        ctx.addPath(path)
        ctx.fillPath()

        ctx.setStrokeColor(red: 0.79, green: 0.95, blue: 0.25, alpha: 0.90)
        ctx.setLineWidth(1.2)
        ctx.addPath(path)
        ctx.strokePath()

        let tl = cachedTextLine(text, styleID: 4)
        drawCenteredTextLine(tl, in: ctx, centerX: r.midX, centerY: r.midY, yOffset: -0.5)

        ctx.restoreGState()
    }

    // MARK: - Geometry & Color Helpers

    private static func keycapLegend(_ key: PhysicalKey) -> String {
        switch key {
        case .escape: return "ESC"
        case .tab: return "⇥"
        case .capsLock: return "⇪"
        case .leftShift, .rightShift: return "⇧"
        case .leftControl, .rightControl: return "⌃"
        case .leftOption, .rightOption: return "⌥"
        case .leftCommand, .rightCommand: return "⌘"
        case .backspace: return "⌫"
        case .enter: return "↵"
        case .space: return ""
        default: return key.badgeLabel
        }
    }

    private static func quadPoint(_ p0: CGPoint, _ p1: CGPoint, _ p2: CGPoint, t: CGFloat) -> CGPoint {
        let mt = 1 - t
        return CGPoint(
            x: mt * mt * p0.x + 2 * mt * t * p1.x + t * t * p2.x,
            y: mt * mt * p0.y + 2 * mt * t * p1.y + t * t * p2.y
        )
    }

    private static func quadTangent(_ p0: CGPoint, _ p1: CGPoint, _ p2: CGPoint, t: CGFloat) -> CGPoint {
        let mt = 1 - t
        return CGPoint(
            x: 2 * mt * (p1.x - p0.x) + 2 * t * (p2.x - p1.x),
            y: 2 * mt * (p1.y - p0.y) + 2 * t * (p2.y - p1.y)
        )
    }

    private static func roundedQuadPath(
        tl: CGPoint, tr: CGPoint, br: CGPoint, bl: CGPoint, radius: CGFloat
    ) -> CGPath {
        let p = CGMutablePath()
        let midTop = CGPoint(x: (tl.x + tr.x) * 0.5, y: (tl.y + tr.y) * 0.5)
        p.move(to: midTop)
        p.addArc(tangent1End: tr, tangent2End: br, radius: radius)
        p.addArc(tangent1End: br, tangent2End: bl, radius: radius)
        p.addArc(tangent1End: bl, tangent2End: tl, radius: radius)
        p.addArc(tangent1End: tl, tangent2End: tr, radius: radius)
        p.closeSubpath()
        return p
    }

    /// HSV → RGBA, used by the keyboard marquee for its one-hue-cycle-per-sweep backlight.
    private static func hsvRGBA(hue h: CGFloat, saturation s: CGFloat, value v: CGFloat) -> RGBA {
        var hue = h.truncatingRemainder(dividingBy: 1.0)
        if hue < 0 { hue += 1 }
        let c = v * s
        let x = c * (1 - abs((hue * 6.0).truncatingRemainder(dividingBy: 2.0) - 1))
        let m = v - c
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        switch Int(hue * 6.0) % 6 {
        case 0: r = c; g = x
        case 1: r = x; g = c
        case 2: g = c; b = x
        case 3: g = x; b = c
        case 4: r = x; b = c
        default: r = c; b = x
        }
        return RGBA(r + m, g + m, b + m, 1.0)
    }

    private static func drawRadialGlow(in ctx: CGContext, center: CGPoint, radius: CGFloat, color: RGBA) {
        guard radius > 0, color.a > 0.001, let mask = radialGlowMask else { return }
        let drawR = radius * (32.0 / 31.0)
        let rect = CGRect(x: center.x - drawR, y: center.y - drawR, width: drawR * 2, height: drawR * 2)
        ctx.saveGState()
        ctx.clip(to: rect, mask: mask)
        color.setFill(in: ctx)
        ctx.fill(rect)
        ctx.restoreGState()
    }
}
