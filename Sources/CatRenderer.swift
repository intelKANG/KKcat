import Foundation
import CoreGraphics
import CoreText
import AppKit

enum CatHitZone {
    case none
    case head
    case body
    case permissionPill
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
        coat == .shorthair || coat == .orangeWhite || coat == .silverShaded || coat == .silverWuhua || coat == .tabbyMittens
    }
    private static func isCustomHomeCat(_ coat: CatCoatTheme) -> Bool {
        coat == .silverWuhua || coat == .silverShaded || coat == .tabbyMittens
    }
    private static func bodyRGBA(_ coat: CatCoatTheme) -> RGBA {
        switch coat {
        case .silverWuhua:  return .hex(0xEBECED)
        case .silverShaded: return .hex(0xC6CBD1)
        case .tabbyMittens: return .hex(0x585147)
        case .shorthair:    return .hex(0xC2C5C1)
        case .orangeWhite:  return .hex(0xF2EEE4)
        default:            return catBlackRGBA
        }
    }
    private static func limbRGBA(_ coat: CatCoatTheme) -> RGBA {
        switch coat {
        case .silverWuhua:  return .hex(0xF3F2EE)
        case .silverShaded: return .hex(0xD8DCE0)
        case .tabbyMittens: return .hex(0x4E473E)
        case .orangeWhite:  return .hex(0xD8AA73)
        default:            return bodyRGBA(coat)
        }
    }
    private static func pawRGBA(_ coat: CatCoatTheme) -> RGBA {
        switch coat {
        case .silverWuhua:  return .hex(0xFBFBF8)
        case .silverShaded: return .hex(0xF6F6F3)
        case .tabbyMittens: return .hex(0xF8F7F3)
        case .shorthair, .orangeWhite: return .hex(0xF2EEE4)
        case .siamese:      return siamesePointRGBA
        case .classicBlack: return catBlackRGBA
        }
    }
    private static func earTailRGBA(_ coat: CatCoatTheme) -> RGBA {
        switch coat {
        case .silverWuhua:  return .hex(0xD6D8DC)
        case .silverShaded: return .hex(0xBFC0C3)
        case .tabbyMittens: return .hex(0x453F37)
        case .siamese:      return siamesePointRGBA
        default:            return limbRGBA(coat)
        }
    }
    private static func creaseRGBA(_ coat: CatCoatTheme) -> RGBA {
        switch coat {
        case .silverWuhua:  return .hex(0x9BA0A8, 0.50)
        case .silverShaded: return .hex(0x858B94, 0.56)
        case .tabbyMittens: return .hex(0x23211E, 0.68)
        case .shorthair, .orangeWhite: return .hex(0x8B8171, 0.60)
        default:            return contourMintRGBA
        }
    }

    private static func eyePrimaryRGBA(_ theme: EyeColorTheme) -> RGBA {
        switch theme {
        case .wuhuaEmerald:   return RGBA(0.35, 0.56, 0.48, 1.0)
        case .emeraldSilver:  return RGBA(0.60, 0.63, 0.53, 1.0)
        case .oliveMeadow:    return RGBA(0.70, 0.80, 0.39, 1.0)
        case .neonChartreuse: return RGBA(0.79, 0.95, 0.25, 1.0)
        case .siameseBlue:    return RGBA(0.69, 0.855, 0.95, 1.0)
        case .warmAmber:      return RGBA(0.98, 0.76, 0.22, 1.0)
        case .iceCyan:        return RGBA(0.45, 0.92, 0.96, 1.0)
        case .referenceHazel: return RGBA(218.0 / 255.0, 178.0 / 255.0, 87.0 / 255.0, 1.0)
        }
    }

    private static func eyeGlowRGBA(_ theme: EyeColorTheme) -> RGBA {
        switch theme {
        case .wuhuaEmerald:   return RGBA(0.42, 0.66, 0.56, 0.85)
        case .emeraldSilver:  return RGBA(0.62, 0.66, 0.55, 0.85)
        case .oliveMeadow:    return RGBA(0.72, 0.84, 0.38, 0.85)
        case .neonChartreuse: return RGBA(0.77, 0.95, 0.24, 0.85)
        case .siameseBlue:    return RGBA(0.68, 0.85, 0.95, 0.80)
        case .warmAmber:      return RGBA(0.98, 0.74, 0.20, 0.85)
        case .iceCyan:        return RGBA(0.42, 0.90, 0.98, 0.85)
        case .referenceHazel: return RGBA(218.0 / 255.0, 178.0 / 255.0, 87.0 / 255.0, 0.85)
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
            for (idx, m) in rawMarks.enumerated() {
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

    private static let cgColorWhite          = RGBA.white.cgColor
    private static let cgColorBadgeText      = RGBA(0.12, 0.12, 0.14, 1.0).cgColor
    private static let cgColorPermissionText = RGBA(0.95, 0.97, 0.90, 1.0).cgColor
    private static let cgColorKeyLegendDark  = RGBA(0.14, 0.14, 0.16, 0.78).cgColor
    private static let cgColorKeyLegendLight = RGBA(0.88, 0.90, 0.92, 0.82).cgColor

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

    private static func headHitCenter(for physics: CatPhysics, coat: CatCoatTheme) -> CGPoint {
        let cx = CatPhysics.seatAnchor.x + physics.bodyShiftX.value
        let breath = physics.breathingOffset
        let siameseLift: CGFloat = (coat == .siamese) ? -3.0 : 0.0
        return CGPoint(x: cx + physics.bodyTilt.value * 42, y: 124 + siameseLift + physics.headOffsetY.value + breath)
    }

    /// Hit test in 360x320 logical canvas coordinates for smart click-through & petting.
    static func hitTest(point p: CGPoint, physics: CatPhysics, showPermissionPill: Bool) -> CatHitZone {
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

        // Mini keyboard & mouse area (allows dragging by grabbing keyboard too)
        let kbRect = CGRect(x: 58, y: 232, width: 236, height: 64)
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
        if showPermissionPill && permissionPillRect.insetBy(dx: -4, dy: -4).contains(p) {
            return (.permissionPill, false)
        }

        let settings = CatSettings.shared
        guard settings.duoMode else {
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

        // Shared keyboard & mouse area (centered at +kbDuoOffsetX in duo canvas)
        let kbRect = CGRect(x: 58.0 + kbDuoOffsetX, y: 232.0, width: 236.0, height: 64.0)
        if kbRect.contains(p) {
            return (.body, false)
        }

        return (.none, false)
    }

    /// Draws ONLY mini mouse + angled 65% mechanical keyboard in active logical canvas coordinates
    /// (`360x320` solo, `(368+spacing)x320` duo), handling `flipped` mirror and `kbOffsetX` identically to `draw`.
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
        drawMouse(in: ctx, physics: physics, theme: settings.keyboardTheme)
        drawKeyboard(
            in: ctx,
            physics: physics,
            theme: settings.keyboardTheme,
            eyeTheme: settings.eyeTheme,
            showLegends: settings.showKeyLegends,
            flipped: flipped,
            marquee: physics.isMarqueeAnimating
        )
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
                scruff: scruff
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
                blend: bellyBlend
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
        let localHeadCenter = CGPoint(x: baseHead.x - lieS * 4.0, y: baseHead.y + lieS * 60.0)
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

        // 6. Hind Foot (3rd simultaneous key easter egg!)
        if physics.hindFootActive.value > 0.03 {
            drawHindFoot(in: ctx, seatX: seatX, seatY: seatY, physics: physics, coat: coat)
        }

        // 7. 2.5D Turning Head Features: Luminous Eyes & Whiskers
        drawHeadFeatures(in: ctx, center: localHeadCenter, physics: physics, eyeTheme: eyeTheme, coat: coat)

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
                blend: bellyBlend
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
        let isChubby = (coat == .silverShaded)
        let isWuhua = (coat == .silverWuhua)
        let isSlim = (coat == .tabbyMittens)

        let spreadX: CGFloat = isChubby ? 48.0 : (isWuhua ? 45.2 : (isSlim ? 39.2 : 43.0))
        let crownY: CGFloat = isChubby ? -36.5 : (isWuhua ? -36.0 : -35.5)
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
        let crownTop = projectHead3D(x: 0, y: crownY, z: 6.0, yawRad: yawRad, pitchRad: pitchRad).pt
        let leftCtrl = projectHead3D(x: -spreadX * 0.88, y: crownY * 0.92, z: 5.0, yawRad: yawRad, pitchRad: pitchRad).pt
        let rightCtrl = projectHead3D(x: spreadX * 0.88, y: crownY * 0.92, z: 5.0, yawRad: yawRad, pitchRad: pitchRad).pt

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

        ctx.restoreGState()
    }

    private static func drawMusicNotes(
        in ctx: CGContext,
        physics: CatPhysics,
        eyeTheme: EyeColorTheme,
        isFlipped: Bool
    ) {
        let primary = eyePrimaryRGBA(eyeTheme)
        for note in physics.musicNotes {
            let p = max(0, min(1, note.age / max(0.001, note.lifetime)))
            let fadeIn = min(1.0, p / 0.16)
            let fadeOut = p > 0.66 ? max(0, 1.0 - (p - 0.66) / 0.34) : 1.0
            let alpha = fadeIn * fadeOut * 0.94
            guard alpha > 0.01 else { continue }

            let noteScale: CGFloat = 0.78 + 0.28 * min(1.0, p / 0.25)
            let sway = sin(p * .pi * 2.6 + (note.isDoubleNote ? 1.2 : 0.0)) * 0.16

            ctx.saveGState()
            ctx.setAlpha(alpha)
            ctx.translateBy(x: note.position.x, y: note.position.y)
            ctx.rotate(by: sway)
            ctx.scaleBy(x: isFlipped ? -noteScale : noteScale, y: noteScale)

            let outlineRGBA = RGBA(0.08, 0.09, 0.11, 0.58)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)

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
        scruff: CGFloat
    ) {
        let s = max(0, min(1, (scruff - 0.15) / 0.85))
        let stretch = s * s * (3.0 - 2.0 * s)

        let isSiamese = (coat == .siamese)
        let isChubby = (coat == .silverShaded)
        let isWuhua = (coat == .silverWuhua)
        let isSlim = (coat == .tabbyMittens)
        let drawBlackRim = (coat == .classicBlack)

        // Coat-specific dangling Long-Cat proportions: Milkee pear hang vs Matcha noodle stretch vs Wuhua snow-cream fluff!
        let headW: CGFloat = isChubby ? 42.0 : (isWuhua ? 40.5 : (isSlim ? 34.5 : (isSiamese ? 36.5 : 38.5)))
        let headH: CGFloat = isChubby ? 31.0 : (isWuhua ? 30.5 : 29.0)
        let waistW: CGFloat = isChubby ? 38.5 : (isWuhua ? 33.5 : (isSlim ? 24.5 : (isSiamese ? 28.0 : 32.0)))
        let bellyW: CGFloat = isChubby ? 46.5 : (isWuhua ? 40.0 : (isSlim ? 29.5 : (isSiamese ? 34.0 : 38.5)))
        let bodyLen: CGFloat = (isChubby ? 74.0 : (isSlim ? 88.0 : (isSiamese ? 84.0 : 80.0))) + stretch * (isSlim ? 36.0 : (isChubby ? 22.0 : 28.0))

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
            control1: CGPoint(x: headW * 0.68, y: headY - headH),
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
            control2: CGPoint(x: -headW * 0.68, y: headY - headH)
        )
        bodyPath.closeSubpath()

        // Dangling tail curve behind rump driven by scruffTailSwing + lazy sway
        let tWag = sin(physics.tailPhase * 1.1) * 5.0 + tailSwing * 30.0
        let tailRoot = CGPoint(x: (physics.mirrorTail ? -1.0 : 1.0) * 6.0, y: rumpY - 2.0)
        let tailC1 = CGPoint(x: tailRoot.x + tWag * 0.55, y: rumpY + 24.0)
        let tailC2 = CGPoint(x: tailRoot.x + tWag * 1.10 + (physics.mirrorTail ? -12.0 : 12.0), y: rumpY + 42.0)
        let tailTip = CGPoint(x: tailRoot.x + tWag * 1.35 + (physics.mirrorTail ? -8.0 : 8.0), y: rumpY + 54.0)
        let tailW: CGFloat = isChubby ? 12.5 : (isWuhua ? 11.0 : (isSlim ? 9.0 : (isSiamese ? 9.2 : 10.8)))

        // Dangling hind legs
        let hindSpread: CGFloat = isChubby ? 21.0 : (isSlim ? 14.5 : (isSiamese ? 15.5 : 18.0))
        let hindLen: CGFloat = (isSlim ? 30.0 : (isChubby ? 22.0 : 25.0)) + stretch * 8.0
        let hindW: CGFloat = isChubby ? 15.5 : (isSlim ? 11.8 : 13.5)
        let hindSway = swingAngle * 14.0

        // Dangling front arms hanging softly down-inward over chest
        let armSpread: CGFloat = isChubby ? 26.0 : (isSlim ? 19.0 : (isSiamese ? 20.5 : 23.0))
        let armStartY: CGFloat = neckY + 12.0
        let armLen: CGFloat = (isSlim ? 42.0 : (isChubby ? 32.0 : 36.0)) + stretch * 6.0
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
        earTailRGBA(coat).setStroke(in: ctx)
        ctx.setLineWidth(tailW)
        ctx.setLineCap(.round)
        ctx.move(to: tailRoot)
        ctx.addCurve(to: tailTip, control1: tailC1, control2: tailC2)
        ctx.strokePath()
        ctx.restoreGState()

        // 2. Dangling Hind Legs + Cute Pink/Coat Toe Beans
        for sign: CGFloat in [-1, 1] {
            let topPt = CGPoint(x: sign * hindSpread, y: rumpY - 4.0)
            let botPt = CGPoint(x: sign * (hindSpread + 2.0) + hindSway, y: rumpY + hindLen)
            let midPt = CGPoint(x: sign * (hindSpread + 1.5) + hindSway * 0.4, y: rumpY + hindLen * 0.5)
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
                RGBA.hex(0xE8A2AB, 0.82).setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: botPt.x - 2.4, y: botPt.y - 0.8, width: 4.8, height: 3.4))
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
        }
        ctx.restoreGState()

        // Plush contour rim on light coats
        if coat == .siamese || coat == .silverShaded || coat == .silverWuhua {
            let rimCol: RGBA = coat == .siamese
                ? siameseOutlineRGBA
                : (coat == .silverWuhua ? RGBA.hex(0x9EA4AE, 0.48) : RGBA.hex(0x888F98, 0.46))
            rimCol.setStroke(in: ctx)
            ctx.setLineWidth(1.05)
            ctx.addPath(bodyPath)
            ctx.strokePath()
        }

        // 5. Dangling Front Arms (hanging helplessly down in front of chest!)
        let armW: CGFloat = isChubby ? 15.0 : (isSlim ? 11.5 : 13.0)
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
                endWidth: armW * 0.82,
                outlineOnLeftSide: sign > 0,
                outlineAlpha: 0.72,
                coat: coat
            )
        }

        // 6. Front-Facing Expressive Face (Wide-Eyed Surprised OR @ @ Shake-Dizzy Spiral Eyes!)
        let scruffDizzy = max(0, min(1, physics.scruffDizzyIntensity.value))
        let eyeRGBA = eyePrimaryRGBA(eyeTheme)
        let eyeSpread: CGFloat = isWuhua ? 15.5 : 14.0
        let eyeY = headY - 1.5

        for isLeft in [true, false] {
            let sign: CGFloat = isLeft ? -1.0 : 1.0
            ctx.saveGState()
            ctx.translateBy(x: sign * eyeSpread, y: eyeY)

            if scruffDizzy > 0.12 {
                // Spinning @ @ spiral eyes!
                ctx.setFillColor(red: 0.98, green: 0.98, blue: 0.96, alpha: 0.95)
                ctx.fillEllipse(in: CGRect(x: -10.5, y: -10.0, width: 21.0, height: 20.0))
                ctx.setStrokeColor(red: 0.14, green: 0.14, blue: 0.18, alpha: 0.95)
                ctx.setLineWidth(1.8)
                ctx.setLineCap(.round)
                let spiral = CGMutablePath()
                let spin = physics.dizzyPhase * (isLeft ? 1.0 : -1.0)
                for step in 0...40 {
                    let t = CGFloat(step) / 40.0
                    let theta = spin + t * .pi * 5.2
                    let rad = 1.0 + t * 7.8
                    let px = cos(theta) * rad
                    let py = sin(theta) * rad
                    if step == 0 { spiral.move(to: CGPoint(x: px, y: py)) }
                    else { spiral.addLine(to: CGPoint(x: px, y: py)) }
                }
                ctx.addPath(spiral)
                ctx.strokePath()
            } else {
                // Adorable wide-eyed dangling cat eyes!
                let rx: CGFloat = 10.2
                let ry: CGFloat = 10.6
                let eyeRect = CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)
                if coat == .silverWuhua || coat == .silverShaded || coat == .tabbyMittens {
                    RGBA.hex(0x1B1D1E, 0.88).setFill(in: ctx)
                    ctx.fillEllipse(in: eyeRect.insetBy(dx: -1.2, dy: -1.1))
                }
                eyeRGBA.setFill(in: ctx)
                ctx.fillEllipse(in: eyeRect)

                let pupilR: CGFloat = isWuhua ? 7.6 : 6.4
                catBlackRGBA.setFill(in: ctx)
                ctx.fillEllipse(in: CGRect(x: -pupilR, y: -pupilR, width: pupilR * 2, height: pupilR * 2))

                ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.94)
                ctx.fillEllipse(in: CGRect(x: -4.2, y: -4.8, width: 3.8, height: 3.8))
                ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.65)
                ctx.fillEllipse(in: CGRect(x: 1.8, y: 1.8, width: 2.0, height: 2.0))
            }
            ctx.restoreGState()
        }

        // Cute nose + tiny helpless `o` / `ω` mouth
        let noseColor: RGBA = (coat == .classicBlack || coat == .siamese)
            ? RGBA(0.16, 0.11, 0.10, 0.95)
            : (coat == .silverWuhua ? RGBA.hex(0xE48B86) : RGBA.hex(0xD4838C))
        let noseY = headY + 7.2
        let nosePath = CGMutablePath()
        nosePath.move(to: CGPoint(x: -2.4, y: noseY - 1.2))
        nosePath.addLine(to: CGPoint(x: 2.4, y: noseY - 1.2))
        nosePath.addLine(to: CGPoint(x: 0, y: noseY + 1.8))
        nosePath.closeSubpath()
        noseColor.setFill(in: ctx)
        ctx.addPath(nosePath)
        ctx.fillPath()

        if scruffDizzy > 0.12 {
            // Wobbly little dizzy 'o' mouth
            RGBA.hex(0xD66E7C, 0.90).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -3.2, y: noseY + 3.2, width: 6.4, height: 5.2))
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
        let wCol: RGBA = (coat == .classicBlack || coat == .tabbyMittens)
            ? RGBA(0.95, 0.96, 0.96, 0.78)
            : RGBA.hex(0x7A7E85, 0.58)
        wCol.setStroke(in: ctx)
        ctx.setLineWidth(1.0)
        ctx.setLineCap(.round)
        for sign: CGFloat in [-1, 1] {
            for (dy, endDy): (CGFloat, CGFloat) in [(5.5, 4.0), (9.0, 9.2), (12.5, 14.0)] {
                ctx.move(to: CGPoint(x: sign * 21.0, y: headY + dy))
                ctx.addLine(to: CGPoint(x: sign * 35.0, y: headY + endDy))
            }
        }
        ctx.strokePath()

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
        let siameseLift: CGFloat = coat == .siamese ? -3 : 0
        let scruff = max(0, min(1, physics.scruffDrag.value))
        return CGPoint(
            x: CatPhysics.seatAnchor.x + physics.bodyShiftX.value + physics.bodyTilt.value * 36 + physics.headYaw.value * 7.5,
            y: 126 + siameseLift + physics.headOffsetY.value + physics.headPitch.value * 4.8 + physics.breathingOffset * 1.1 - scruff * 22.0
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
        }

        // Mouse body (palm-rest dome toward cat at top, click buttons & scroll wheel away from cat at bottom!)
        bodyColor.setFill(in: ctx)
        ctx.fillEllipse(in: bodyRect)

        // Subtle click flash highlight (cat-facing: left button = inner right side, right button = outer left side!)
        if physics.mousePressLeft.value > 0.05 {
            ctx.saveGState()
            ctx.addEllipse(in: bodyRect)
            ctx.clip()
            ctx.setFillColor(red: 0.79, green: 0.95, blue: 0.25, alpha: 0.38 * physics.mousePressLeft.value)
            ctx.fill(CGRect(x: 0, y: 0, width: 14, height: 17))
            ctx.restoreGState()
        }
        if physics.mousePressRight.value > 0.05 {
            ctx.saveGState()
            ctx.addEllipse(in: bodyRect)
            ctx.clip()
            ctx.setFillColor(red: 0.79, green: 0.95, blue: 0.25, alpha: 0.38 * physics.mousePressRight.value)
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
            ctx.setStrokeColor(red: 0.79, green: 0.95, blue: 0.25, alpha: 0.85 * midPress)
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
        let fillCGColor: CGColor
        let border: CGColor
        let legend: KeyLegendLayout?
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

        let glowRGBA = eyeGlowRGBA(eyeTheme)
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

        let caseDepth: CGFloat = 4.5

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
            keyBorderColor = RGBA(0.78, 0.77, 0.74, 0.75)
            accentColor = RGBA(0.97, 0.70, 0.16, 1.0)
        case .midnightHacker:
            baseColor = RGBA(0.06, 0.06, 0.08, 1.0)
            deckColor = RGBA(0.10, 0.11, 0.13, 1.0)
            keyColor = RGBA(0.21, 0.22, 0.25, 1.0)
            keyBorderColor = RGBA(0.11, 0.11, 0.13, 0.95)
            accentColor = RGBA(0.77, 0.94, 0.25, 1.0)
        case .retroCream:
            baseColor = RGBA(0.25, 0.24, 0.22, 1.0)
            deckColor = RGBA(0.38, 0.36, 0.33, 1.0)
            keyColor = RGBA(0.90, 0.88, 0.82, 1.0)
            keyBorderColor = RGBA(0.68, 0.65, 0.60, 0.85)
            accentColor = RGBA(0.88, 0.42, 0.24, 1.0)
        }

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
            deckColor.setFill(in: ctx)
            ctx.addPath(topChassis)
            ctx.fillPath()
        }

        // Individual keycaps — vector paths + cached CoreText CTLine legends (zero per-key bitmaps!)
        let padU: CGFloat = 0.0028
        let padV: CGFloat = 0.014
        let border = keyBorderColor.cgColor
        let keyCG = keyColor.cgColor
        let accentCG = accentColor.cgColor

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
            let fill = cap.isAmberAccent ? accentColor : keyColor
            let fillCG = cap.isAmberAccent ? accentCG : keyCG

            var legendLayout: KeyLegendLayout?
            if style.showLegends {
                let isSpace = cap.key == .space
                let legend = isSpace ? "space" : keycapLegend(cap.key)
                if !legend.isEmpty {
                    var labelCenter = center
                    if isSpace {
                        labelCenter = KeyboardLayout.screenQuadPoint(su: su0 + (su1 - su0) * 0.82, sv: (sv0 + sv1) * 0.5)
                    }
                    let textCG = (cap.isAmberAccent || style.theme != .midnightHacker) ? cgColorKeyLegendDark : cgColorKeyLegendLight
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
                fillCGColor: fillCG,
                border: border,
                legend: legendLayout
            )
        }

        let idle = KeyboardBitmap(bounds: bounds, scale: style.scale) { ctx in
            chassis?.draw(in: ctx)
            for key in keys {
                drawKeycap(in: ctx, path: key.path, fill: key.fillCGColor, border: key.border)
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
        if backlight == nil && glow <= 0.001 {
            drawKeycap(in: ctx, path: key.path, fill: key.fillCGColor, border: key.border)
            key.legend?.draw(in: ctx)
            return
        }

        let pressDepth = glow * 1.9
        let center = CGPoint(x: key.center.x, y: key.center.y + pressDepth)
        let illumination = backlight?.illumination(at: center) ?? 0
        var color = key.fill
        if let backlight, illumination > 0.015 {
            let lit = backlight.color.blended(with: .white, t: illumination * illumination * 0.5)
            color = color.blended(with: lit, t: illumination * 0.88)
        }
        if glow > 0.02 {
            color = color.blended(with: glowRGBA, t: glow * 0.55)
        }

        ctx.saveGState()
        if pressDepth > 0.001 {
            ctx.translateBy(x: 0, y: pressDepth)
        }
        color.setFill(in: ctx)
        if let backlight, illumination > 0.10 {
            backlight.color.withAlpha(illumination * 215.0 / 255.0).setStroke(in: ctx)
            ctx.setLineWidth(1.0)
        } else {
            ctx.setStrokeColor(key.border)
            ctx.setLineWidth(0.65)
        }
        ctx.addPath(key.path)
        ctx.drawPath(using: .fillStroke)

        if let backlight, illumination > 0.45 {
            ctx.saveGState()
            ctx.translateBy(x: key.center.x, y: key.center.y)
            ctx.scaleBy(x: 15.0, y: 10.5)
            let bloom = (illumination - 0.45) / 0.55
            drawRadialGlow(in: ctx, center: .zero, radius: 1.0,
                           color: backlight.color.withAlpha(bloom * 135.0 / 255.0))
            ctx.restoreGState()
        }
        key.legend?.draw(in: ctx)
        ctx.restoreGState()
    }

    private static func drawKeycap(in ctx: CGContext, path: CGPath, fill: CGColor, border: CGColor,
                                   borderWidth: CGFloat = 0.65) {
        ctx.setFillColor(fill)
        ctx.setStrokeColor(border)
        ctx.setLineWidth(borderWidth)
        ctx.addPath(path)
        ctx.drawPath(using: .fillStroke)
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

    static func tailCurve(_ physics: CatPhysics)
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

        // Signature low sweep out to the right, then playful upward curl at the tip!
        let baseRoot = CGPoint(x: seatX + 34, y: seatY - 6)
        let reach = max(0, min(1, physics.tailTyping.value))
        let target = physics.tailTip.point
        let flickScale = (1.0 - reach) * (1.0 - lieS)
        let fx = physics.tailFlick.point.x * flickScale
        let fy = physics.tailFlick.point.y * flickScale
        let curl = physics.tailCurl.value * flickScale
        let baseC1 = CGPoint(x: seatX + 64 + 12 * reach + fx * 0.25, y: seatY + 2 + wag1 * 0.35 + huntDrop * 0.4 - 18 * reach + fy * 0.22 + curl * 0.35)
        let idleC2 = CGPoint(x: seatX + 66 + wag2 * 0.4 + fx * 0.65 - curl * 0.45, y: seatY - 26 + wag1 * 0.7 + huntDrop + fy * 0.60 - curl * 0.55)
        let idleTip = CGPoint(x: seatX + 91 + wag2 * 0.5 + fx, y: seatY - 30 + wag1 * 0.85 + huntDrop + fy)
        let baseC2 = CGPoint(x: idleC2.x + (target.x + 24 - idleC2.x) * reach, y: idleC2.y + (target.y - 30 - idleC2.y) * reach)
        let baseTip = CGPoint(x: idleTip.x + (target.x - idleTip.x) * reach, y: idleTip.y + (target.y - idleTip.y) * reach)

        // When curling up to sleep, tail sweeps smoothly around the front to wrap cozily around the cat ball!
        let wagDamp: CGFloat = physics.sleepiness >= 0.98 ? 0 : (1.0 - min(1.0, max(0.0, (physics.sleepiness - 0.83) / 0.15)))
        let sleepWag = sin(p * 0.6) * 2.0 * wagDamp
        let wrapRoot = CGPoint(x: seatX + 40, y: seatY - 2)
        let wrapC1 = CGPoint(x: seatX + 54, y: seatY + 13)
        let wrapC2 = CGPoint(x: seatX + 14, y: seatY + 17)
        let wrapTip = CGPoint(x: seatX - 28, y: seatY + 8 + sleepWag)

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
        let (root, c1, c2, tip) = tailCurve(physics)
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
        earTailRGBA(coat).setStroke(in: ctx)
        let tailWidth: CGFloat = coat == .silverShaded ? 13.0 : (coat == .silverWuhua ? 11.4 : (coat == .tabbyMittens ? 9.2 : (coat == .siamese ? 9.5 : 11.0)))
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
            if coat == .tabbyMittens {
                RGBA.hex(0x181716, 0.85).setStroke(in: ctx)
                ringPositions = tabbyTailRings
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
            ctx.setLineWidth(coat == .tabbyMittens ? 3.8 : 3.5); ctx.setLineCap(.butt)
            for t in ringPositions {
                let u = 1-t
                let p = CGPoint(x: u*u*u*root.x + 3*u*u*t*c1.x + 3*u*t*t*c2.x + t*t*t*tip.x,
                                y: u*u*u*root.y + 3*u*u*t*c1.y + 3*u*t*t*c2.y + t*t*t*tip.y)
                let dx = 3*u*u*(c1.x-root.x)+6*u*t*(c2.x-c1.x)+3*t*t*(tip.x-c2.x)
                let dy = 3*u*u*(c1.y-root.y)+6*u*t*(c2.y-c1.y)+3*t*t*(tip.y-c2.y)
                let length = max(0.001, hypot(dx,dy)), nx = -dy/length*9, ny = dx/length*9
                ctx.move(to: CGPoint(x:p.x+nx,y:p.y+ny)); ctx.addLine(to: CGPoint(x:p.x-nx,y:p.y-ny)); ctx.strokePath()
            }
            if coat == .tabbyMittens || coat == .silverShaded || coat == .silverWuhua {
                let tipRGBA: RGBA = coat == .tabbyMittens
                    ? RGBA.hex(0x181716, 0.92)
                    : (coat == .silverWuhua ? RGBA.hex(0x787E87, 0.48) : RGBA.hex(0x636870, 0.55))
                tipRGBA.setFill(in: ctx)
                let capR = tailWidth * 0.62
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
        let isChubby = (coat == .silverShaded)
        let isWuhua = (coat == .silverWuhua)
        let isSlim = (coat == .tabbyMittens)
        let snackPuff = max(0, min(1, physics.snackCheekPuff))
        let cheekPuffExpand = snackPuff * 4.5
        let cheekShift = yaw * 3.0
        let crownDrop = pitch * 2.0
        // Wuhua: sweet plump apple-round cheeks (45.4) paired with a balanced mochi-soft torso (47.5)!
        let cheekHalfW: CGFloat = (isChubby ? 48.5 : (isWuhua ? 45.4 : (isSlim ? 38.6 : 42.5))) + cheekPuffExpand
        let crownCtrlW: CGFloat = isChubby ? 30.5 : (isWuhua ? 27.8 : (isSlim ? 23.5 : (isSiamese ? 25.0 : 26.0)))
        let crownBaseY: CGFloat = isChubby ? -30.5 : (isWuhua ? -30.2 : (isSiamese ? -29.5 : -30.0))
        let cheekY: CGFloat = (isChubby ? 7.8 : (isWuhua ? 6.8 : (isSlim ? 4.2 : (isSiamese ? 6.5 : 5.0)))) + snackPuff * 1.4
        let neckPinchX: CGFloat = isChubby ? 0.4 : (isWuhua ? 2.6 : (isSlim ? 5.6 : (isSiamese ? 6.5 : 2.5)))
        let neckCtrlY: CGFloat = (isChubby ? 26.5 : (isWuhua ? 25.5 : (isSiamese ? 27.5 : 24.0))) + snackPuff * 1.2
        let hipHalfW: CGFloat = isChubby ? 56.5 : (isWuhua ? 47.5 : (isSlim ? 41.8 : (isSiamese ? 44.5 : 49.0)))
        let waistCtrlW: CGFloat = isChubby ? 59.5 : (isWuhua ? 49.5 : (isSlim ? 42.0 : (isSiamese ? 41.0 : 51.5)))
        let waistCtrlY: CGFloat = isChubby ? -46.0 : (isSiamese ? -50.0 : -48.0)
        let botOuterW: CGFloat = isChubby ? 53.5 : (isWuhua ? 45.5 : (isSlim ? 39.0 : (isSiamese ? 42.0 : 47.0)))
        let botInnerW: CGFloat = isChubby ? 41.0 : (isWuhua ? 34.5 : (isSlim ? 30.0 : (isSiamese ? 32.0 : 36.0)))
        let botHalfW: CGFloat = isChubby ? 28.0 : (isWuhua ? 23.5 : (isSlim ? 20.5 : (isSiamese ? 22.0 : 24.0)))
        let leftCheekX: CGFloat = -cheekHalfW + cheekShift * 0.4
        let rightCheekX: CGFloat = cheekHalfW + cheekShift * 0.4

        // ONE single tangent-continuous closed cubic Bezier path — mathematically impossible to form any ledge or protrusion!
        let crown  = H(cheekShift * 0.2, crownBaseY + crownDrop)
        let rCheek = H(rightCheekX, cheekY)
        let rHip   = B(hipHalfW, -14)
        let rBot   = B(botHalfW, 12)
        let lBot   = B(-botHalfW, 12)
        let lHip   = B(-hipHalfW, -14)
        let lCheek = H(leftCheekX, cheekY)

        let cheekCtrlTopY: CGFloat = isSiamese ? -13.0 : -14.0
        let path = CGMutablePath()
        path.move(to: crown)
        path.addCurve(to: rCheek, control1: H(crownCtrlW + cheekShift * 0.3, crownBaseY + crownDrop), control2: H(rightCheekX + 1.5, cheekCtrlTopY))
        path.addCurve(to: rHip,   control1: H(rightCheekX - neckPinchX, neckCtrlY), control2: B(waistCtrlW, waistCtrlY + breath * 0.5))
        path.addCurve(to: rBot,   control1: B(botOuterW, 5), control2: B(botInnerW, 12))
        path.addLine(to: lBot)
        path.addCurve(to: lHip,   control1: B(-botInnerW, 12), control2: B(-botOuterW, 5))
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

        ctx.saveGState()
        if coat != .siamese {
            if (coat == .silverShaded || coat == .silverWuhua),
               let grad = (coat == .silverWuhua ? wuhuaBodyGradient : silverShadedBodyGradient) {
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
                drawCoatMarks(in: ctx, seatX: seatX, seatY: seatY, head: headCenter, physics: physics, coat: coat)
                if snackPuff > 0.05 && (coat == .silverShaded || coat == .silverWuhua) {
                    // Extra plush cream-white cheek-pouch fullness when Milkee stuffs snacks in its cheeks!
                    RGBA.hex(0xF8F7F3, 0.92 * snackPuff).setFill(in: ctx)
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

        // Ultra-soft plush rim on Siamese & Silver Shaded light bodies so they read crisply on bright desktops
        if coat == .siamese || coat == .silverShaded || coat == .silverWuhua {
            ctx.saveGState()
            let rimCol: RGBA = coat == .siamese
                ? siameseOutlineRGBA
                : (coat == .silverWuhua ? RGBA.hex(0x9EA4AE, 0.46) : RGBA.hex(0x888F98, 0.45))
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
        (isSlim ? limbRGBA(coat) : pawRGBA(coat)).setFill(in: ctx)

        let leftHindX: CGFloat = isChubby ? -41.0 : (isSlim ? -31.5 : (isSiamese ? -31.0 : -35.0))
        let hindW: CGFloat = isChubby ? 18.5 : (isSlim ? 14.0 : (isSiamese ? 15.5 : 17.0))
        let rightHindX: CGFloat = isChubby ? 22.5 : (isSlim ? 17.5 : (isSiamese ? 15.5 : 18.0))
        let leftHindY: CGFloat = isSiamese ? 3.5 : 3.0
        let leftHindH: CGFloat = isSiamese ? 12.0 : 11.0
        let rightHindY: CGFloat = (coat == .classicBlack || isSiamese) ? 4.5 : 3.0
        let rightHindH: CGFloat = (coat == .classicBlack || isSiamese) ? 12.5 : 11.0

        ctx.fillEllipse(in: CGRect(x: leftHindX, y: leftHindY, width: hindW, height: leftHindH))
        if physics.hindFootActive.value < 0.35 {
            ctx.fillEllipse(in: CGRect(x: rightHindX, y: rightHindY, width: hindW, height: rightHindH))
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
        physics: CatPhysics,
        coat: CatCoatTheme
    ) {
        guard let pattern = preparedCoatPatterns[coat] else { return }
        let overlap = min(1, abs(physics.headYaw.value) * max(0, physics.headPitch.value))
        let coverage = overlap * overlap * (3 - 2 * overlap)
        let sleepCurl = min(1.0, max(0.0, physics.sleepiness))
        let torsoYScale = 1.0 - sleepCurl * 0.42

        // Hoist all per-cat trig & body squash factors once per frame (replaces ~350 trig/sqrt calls per cat!)
        let yawRad = physics.headYaw.value * 0.50
        let pitchRad = physics.headPitch.value * 0.36
        let cy = cos(yawRad), syYaw = sin(yawRad)
        let cp = cos(pitchRad), sp = sin(pitchRad)
        let cH = cos(physics.headTilt.value), sH = sin(physics.headTilt.value)

        let syBody = physics.bodySquash.value
        let sxBody = 1.0 + (1.0 - syBody) * 0.55
        let cB = cos(physics.bodyTilt.value), sB = sin(physics.bodyTilt.value)
        let sxBodyC = sxBody * cB
        let sxBodyS = sxBody * sB
        let syBodyC = syBody * cB
        let syBodyS = syBody * sB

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
                    ? max(0.0, 1.0 - max(0.0, (sleepCurl - 0.12) / 0.45))
                    : max(0.25, 1.0 - sleepCurl * 0.55)
            }
            if sleepTorsoFade <= 0.01 { continue }
            ctx.saveGState()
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
        }

        // 2. 3D-Projected Whiskers (outer-side whiskers poke out past silhouette when turning!)
        drawWhiskers3D(in: ctx, yawRad: yawRad, pitchRad: pitchRad, physics: physics, coat: coat)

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
        let center = projectHead3D(x: 0, y: 15.8 + y * 2.4, z: 30.2, yawRad: yawRad, pitchRad: pitchRad).pt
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
            } else if coat == .tabbyMittens {
                // Dragon Li warm brick-terracotta nose with dark tabby nose rim!
                RGBA.hex(0x885245).setFill(in: ctx)
                ctx.addPath(nose); ctx.fillPath()
                RGBA.hex(0x201E1C, 0.88).setStroke(in: ctx)
                ctx.setLineWidth(0.95); ctx.addPath(nose); ctx.strokePath()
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
                    let mouthCol: RGBA = (coat == .tabbyMittens)
                        ? RGBA.hex(0x3D3732, 0.78)
                        : (coat == .silverShaded ? RGBA.hex(0x6D7278, 0.76) : RGBA.hex(0x8B8C86, 0.78))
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
        let isChubby = (coat == .silverShaded)
        let isWuhua = (coat == .silverWuhua)
        let isSlim = (coat == .tabbyMittens)
        // Wuhua: upright, generous sakura-pink inner ears (photo 2 & 5); Chubby: compact wide ears; Slim: tall ears!
        let baseTilt: CGFloat = isChubby ? 0.18 : (isWuhua ? 0.10 : (isSlim ? 0.03 : (isSiamese ? 0.14 : 0.06)))
        let foldAngle = sign * (baseTilt + fold * 0.34) + twitch
        let earLen: CGFloat = isChubby ? 26.2 : (isWuhua ? 32.2 : (isSlim ? 34.8 : (isSiamese ? 29.5 : 32.0)))

        let tipDx = sin(foldAngle) * earLen
        let tipDy = -cos(foldAngle) * earLen

        // Bases anchored comfortably inside the upper skull contour so they merge seamlessly at every yaw/pitch!
        let innerX: CGFloat = isChubby ? 12.5 : (isWuhua ? 10.2 : (isSlim ? 7.8 : (isSiamese ? 10.0 : 9.0)))
        let outerX: CGFloat = isChubby ? 39.5 : (isWuhua ? 37.2 : (isSlim ? 33.0 : (isSiamese ? 35.5 : 35.0)))
        let tipBaseX: CGFloat = isChubby ? 28.0 : (isWuhua ? 25.8 : (isSlim ? 22.5 : (isSiamese ? 25.0 : 24.5)))
        let innerBase3D = projectHead3D(x: sign * innerX, y: isSiamese ? -16.5 : -16.0, z: 0.0, yawRad: yawRad, pitchRad: pitchRad).pt
        let outerBase3D = projectHead3D(x: sign * outerX, y: isChubby ? -3.5 : (isWuhua ? -4.2 : (isSiamese ? -4.5 : -5.0)), z: -2.0, yawRad: yawRad, pitchRad: pitchRad).pt
        let tip3D       = projectHead3D(x: sign * tipBaseX + tipDx, y: (isSiamese ? -18.5 : -20.0) + tipDy, z: -3.0, yawRad: yawRad, pitchRad: pitchRad).pt

        // Soft plush rounded-tip feline ear
        let tipSpread: CGFloat = isChubby ? 4.8 : (isWuhua ? 4.1 : (isSlim ? 3.2 : (isSiamese ? 4.2 : 3.8)))
        let tipLeft  = CGPoint(x: tip3D.x - sign * tipSpread, y: tip3D.y + 2.8)
        let tipRight = CGPoint(x: tip3D.x + sign * tipSpread, y: tip3D.y + 3.2)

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
        earTailRGBA(coat).setFill(in: ctx)
        ctx.addPath(ear)
        ctx.fillPath()
        if isSlim {
            // Crisp dark charcoal ear rim on Dragon Li tabby ears
            RGBA.hex(0x1E1C1A, 0.72).setStroke(in: ctx)
            ctx.setLineWidth(1.25)
            ctx.addPath(ear)
            ctx.strokePath()
        } else if isChubby || isWuhua {
            (isWuhua ? RGBA.hex(0x9BA1AB, 0.50) : RGBA.hex(0x838992, 0.48)).setStroke(in: ctx)
            ctx.setLineWidth(1.0)
            ctx.addPath(ear)
            ctx.strokePath()
        }

        // Inner ear hollow for Siamese, British Silver Shaded, Wuhua & Dragon Li Tabby
        if isSiamese || isChubby || isWuhua || isSlim {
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
            let innerCol: RGBA = isSiamese
                ? siameseInnerEarRGBA
                : (isWuhua ? RGBA.hex(0xECCED2, 0.86) : (isChubby ? RGBA(0.92, 0.84, 0.85, 0.78) : RGBA(0.68, 0.58, 0.50, 0.62)))
            innerCol.setFill(in: ctx)
            ctx.addPath(inner)
            ctx.fillPath()
            if isWuhua {
                // Soft snow-white ear furnishings fluff across the inner ear base (photo 2 & 5!)
                RGBA.hex(0xFAF9F7, 0.88).setStroke(in: ctx)
                ctx.setLineWidth(1.5)
                ctx.setLineCap(.round)
                ctx.move(to: CGPoint(x: inI.x + sign * 1.0, y: inI.y + 1.5))
                ctx.addLine(to: CGPoint(x: (inI.x + outI.x) * 0.52, y: (inI.y + outI.y) * 0.5 - 3.2))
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

        // Eye sits on the front surface of the 3D head sphere — Wuhua has sweet wide-set baby eyes (±18.8) like photos 2 & 5!
        let eyeX: CGFloat = (coat == .silverWuhua) ? 18.8 : 17.2
        let eyeY: CGFloat = (coat == .silverWuhua) ? -2.2 : -2.0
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
            ctx.setFillColor(red: 0.98, green: 0.98, blue: 0.96, alpha: 0.95)
            ctx.fillEllipse(in: CGRect(x: -11.5, y: -11.0, width: 23.0, height: 22.0))
            ctx.setStrokeColor(red: 0.14, green: 0.14, blue: 0.18, alpha: 0.95)
            ctx.setLineWidth(1.85)
            ctx.setLineCap(.round)
            let spiral = CGMutablePath()
            let spin = physics.dizzyPhase * (isLeft ? 1.0 : -1.0)
            for step in 0...42 {
                let t = CGFloat(step) / 42.0
                let theta = spin + t * .pi * 5.2
                let rad = 1.0 + t * 8.6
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

        let isDarkEyeArea = (coat == .classicBlack || coat == .siamese || coat == .tabbyMittens)

        // Mode 0b: Milkee .snackMunch happy `> <` & blissful curved foodie eyes during bites!
        if physics.isSoloPlaying && physics.soloPlayKind == .snackMunch && physics.snackCheekPuff > 0.16 {
            if isDarkEyeArea {
                eyeRGBA.setStroke(in: ctx)
            } else {
                RGBA.hex(0x2B2928, 0.94).setStroke(in: ctx)
            }
            ctx.setLineWidth(2.55)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            let bitePulse = abs(sin(physics.snackMunchPhase))
            if physics.snackCheekPuff > 0.34 && bitePulse > 0.42 {
                // Happy `> <` chomping eyes!
                let outerX = sign * 10.6
                let innerX = -sign * 6.8
                ctx.move(to: CGPoint(x: outerX, y: -4.4))
                ctx.addQuadCurve(to: CGPoint(x: innerX, y: 0.6), control: CGPoint(x: (outerX + innerX) * 0.5, y: -1.6))
                ctx.addQuadCurve(to: CGPoint(x: outerX, y: 5.2), control: CGPoint(x: (outerX + innerX) * 0.5, y: 2.8))
            } else {
                // Blissful upward-curved `⁀ ⁀` crescent foodie eyes!
                ctx.move(to: CGPoint(x: -11.2, y: 2.2))
                ctx.addQuadCurve(to: CGPoint(x: 11.2, y: 2.2), control: CGPoint(x: 0, y: -6.4))
            }
            ctx.strokePath()
            ctx.restoreGState()
            return
        }

        // Mode 1: Happy closed eyes (petting head & Duo snuggle!)
        if physics.isHappyClosedEyes {
            if isDarkEyeArea {
                eyeRGBA.setStroke(in: ctx)
            } else {
                RGBA.hex(0x2F2D2B, 0.92).setStroke(in: ctx)
            }
            ctx.setLineWidth(2.6)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: -11.5, y: 1.0))
            ctx.addQuadCurve(
                to: CGPoint(x: 11.5, y: 1.0),
                control: CGPoint(x: sign * 1.5, y: 3.6)
            )
            ctx.strokePath()
            ctx.restoreGState()
            return
        }

        // Mode 2: Blissful half-squint (petting back/body!)
        if physics.isBlissfulSquint {
            eyeRGBA.setFill(in: ctx)
            let slit = CGMutablePath()
            slit.move(to: CGPoint(x: -11.5, y: -0.5))
            slit.addQuadCurve(to: CGPoint(x: 11.5, y: -0.5), control: CGPoint(x: 0, y: 0.6))
            slit.addQuadCurve(to: CGPoint(x: -11.5, y: -0.5), control: CGPoint(x: 0, y: 4.8))
            slit.closeSubpath()
            ctx.addPath(slit)
            ctx.fillPath()
            if !isDarkEyeArea {
                RGBA.hex(0x2F2D2B, 0.92).setStroke(in: ctx)
                ctx.setLineWidth(2.2)
                ctx.setLineCap(.round)
                ctx.move(to: CGPoint(x: -11.5, y: -0.5))
                ctx.addQuadCurve(to: CGPoint(x: 11.5, y: -0.5), control: CGPoint(x: 0, y: 0.6))
                ctx.strokePath()
            }
            ctx.restoreGState()
            return
        }

        let hunt = max(0, min(1, physics.huntIntensity.value))

        // Subtle feline eye angle (straightens slightly when wide-eyed hunting!)
        ctx.rotate(by: sign * (0.06 * (1.0 - hunt * 0.6)))

        // Eyes grow rounder & slightly larger in full hunting focus!
        let isSiameseEye = (coat == .siamese && eyeTheme == .siameseBlue)
        let isBritishRound = (coat == .silverShaded)
        let isWuhuaEye = (coat == .silverWuhua)
        let rx: CGFloat = isWuhuaEye ? (12.0 + hunt * 0.9) : (isBritishRound ? (12.2 + hunt * 1.1) : (isSiameseEye ? 11.4 + hunt * 1.3 : 12.0 + hunt * 1.1))
        let ry: CGFloat = isWuhuaEye ? (11.5 + hunt * 1.2) : (isBritishRound ? (11.5 + hunt * 1.6) : (isSiameseEye ? 9.8 + hunt * 2.0 : 10.8 + hunt * 1.8))
        let eyeRect = CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)
        let closure = max(0, min(1, physics.effectiveEyeClosure))
        let anger = max(0, min(1, physics.angerIntensity.value))

        // Diagonal clip polygon for angry furrowed V-brow so real forehead fur/stripes show through cleanly!
        let angryCut: CGMutablePath? = anger > 0.15 ? {
            let drop = 7.5 * anger
            let cut = CGMutablePath()
            cut.move(to: CGPoint(x: -sign * (rx + 4.0), y: -6.5 + drop))
            cut.addLine(to: CGPoint(x: sign * (rx + 4.0), y: -7.5))
            cut.addLine(to: CGPoint(x: sign * (rx + 4.0), y: ry + 4.0))
            cut.addLine(to: CGPoint(x: -sign * (rx + 4.0), y: ry + 4.0))
            cut.closeSubpath()
            return cut
        }() : nil

        // Signature dark eyeliner rim on Wuhua, British Silver Shaded & Dragon Li Tabby so eyes pop like real photos!
        if (coat == .silverWuhua || coat == .silverShaded || coat == .tabbyMittens) && closure < 0.85 {
            ctx.saveGState()
            if let cut = angryCut {
                ctx.addPath(cut)
                ctx.clip()
            }
            if closure > 0 {
                ctx.clip(to: CGRect(x: -rx - 3, y: -ry - 2 + (2 * ry + 4) * closure,
                                    width: 2 * rx + 6, height: (2 * ry + 4) * (1 - closure)))
            }
            let linerCol: RGBA = coat == .silverWuhua
                ? RGBA.hex(0x1B1D1E, 0.90)
                : (coat == .silverShaded ? RGBA.hex(0x1C1D1A, 0.92) : RGBA.hex(0x161514, 0.90))
            linerCol.setFill(in: ctx)
            ctx.fillEllipse(in: eyeRect.insetBy(dx: -1.50, dy: -1.42))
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
        let px = gaze.x * (4.2 - hunt * 1.2)
        let py = gaze.y * (3.6 - hunt * 1.0)
        let pScale = physics.pupilScale.value
        // Wuhua signature (photos 1, 2, 3, 5): huge glossy black-grape boba pupils leaving a jewel-like sea-emerald rim!
        let basePupilW: CGFloat = isWuhuaEye ? 14.0 : (isBritishRound ? 9.6 : 5.0)
        let basePupilH: CGFloat = isWuhuaEye ? 16.4 : (isBritishRound ? 14.8 : 13.5)
        let normalW: CGFloat = basePupilW * pScale
        let normalH: CGFloat = basePupilH * min(1.12, pScale)
        let huntDiameter: CGFloat = isWuhuaEye ? 20.2 : 18.8
        let pupilW = normalW + (huntDiameter - normalW) * hunt
        let pupilH = normalH + (huntDiameter - normalH) * hunt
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

        // Tiny crisp white specular sparkle dot (subtle catchlight on translucent Siamese blue eyes + hunting boba sparkle!)
        if hunt > 0.25 {
            let glintAlpha = min(1.0, (hunt - 0.25) / 0.55) * 0.92
            ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: glintAlpha)
            let glintR: CGFloat = 2.1 + hunt * 0.9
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

        // Curved sleeping eyelids (︶ ︶) for ALL coats when asleep!
        if closure >= 0.85 {
            let lidAlpha = min(1.0, (closure - 0.85) / 0.12) * 0.90
            let lidColor: RGBA
            let lidWidth: CGFloat
            if !isDarkEyeArea {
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
            lidColor.setStroke(in: ctx)
            ctx.setLineWidth(lidWidth)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: -10.5, y: 1.2))
            ctx.addQuadCurve(
                to: CGPoint(x: 10.5, y: 1.2),
                control: CGPoint(x: sign * 1.0, y: 6.2)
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
        } else if coat == .tabbyMittens {
            wRGBA = RGBA(0.98, 0.98, 0.96, 0.90) // Crisp bright white whiskers over dark tabby cheeks!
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
        ctx.setLineWidth(coat == .tabbyMittens ? 1.15 : 1.0)
        ctx.setLineCap(.round)

        // 3D cheek whiskers — when turning left, left whiskers naturally poke past silhouette
        // while right whiskers sweep inward across the cheek (exact Xiaohongshu effect!)
        for sign in [-1.0, 1.0] as [CGFloat] {
            let rows: [(CGFloat, CGFloat, CGFloat)] = [
                (10.5, 36.5, 8.8 + wiggle),
                (14.2, 37.8, 14.2 + wiggle * 0.5),
                (18.0, 35.5, 19.6 - wiggle * 0.4)
            ]
            for (y0, xEnd, yEnd) in rows {
                let p0 = projectHead3D(x: sign * 24.0, y: y0, z: 23.0, yawRad: yawRad, pitchRad: pitchRad).pt
                let p2 = projectHead3D(x: sign * xEnd, y: yEnd, z: 14.0, yawRad: yawRad, pitchRad: pitchRad).pt
                let ctrl = CGPoint(x: (p0.x + p2.x) * 0.5, y: (p0.y + p2.y) * 0.5 - 0.8)
                ctx.move(to: p0)
                ctx.addQuadCurve(to: p2, control: ctrl)
            }
        }
        ctx.strokePath()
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
        let isChubby = (coat == .silverShaded)
        let isSlim = (coat == .tabbyMittens)
        let isCustomCat = isCustomHomeCat(coat)
        let siameseLift: CGFloat = isSiamese ? -3.0 : 0.0
        let lie = max(0, min(1, physics.lieIntensity.value))
        let lieS = lie * lie * (3.0 - 2.0 * lie)
        // When curling into a cozy sleeping ball, tuck front legs neatly inward underneath the chin (揣手手)!
        let idleTopX: CGFloat = (isChubby ? 20.5 : (isSlim ? 15.2 : (isSiamese ? 16.5 : 18.0))) - lieS * 5.0
        let idleBotX: CGFloat = (isChubby ? 18.5 : (isSlim ? 14.0 : (isSiamese ? 15.0 : 16.0))) - lieS * 4.5
        let idleBotY: CGFloat = seatY + 12.0 - lieS * 4.0

        if isCustomCat {
            // Unified continuous arm rendering for custom home cats (.silverWuhua, .silverShaded, .tabbyMittens):
            // Shoulder stays at natural chest height (seatY - 31) with smooth width & zero idle/typing mode pop!
            let customStartW: CGFloat = isChubby ? 18.0 : (isSlim ? 15.0 : 16.5)
            let customEndW: CGFloat = isChubby ? 15.0 : (isSlim ? 12.6 : 14.0)
            func customShoulder(_ x: CGFloat) -> CGPoint {
                let sy = physics.bodySquash.value * (1.0 - lieS * 0.42)
                let sx = (1.0 + (1.0 - physics.bodySquash.value) * 0.55) * (1.0 + lieS * 0.03)
                let c = cos(physics.bodyTilt.value), s = sin(physics.bodyTilt.value)
                let baseUp: CGFloat = 31.0 - lieS * 24.0
                let faceBottom = 126 + physics.headOffsetY.value + physics.headPitch.value * 4.8 + breath * 1.1 + 42
                return CGPoint(
                    x: seatX + x * sx * c + baseUp * sy * s,
                    y: max(seatY + x * sx * s - baseUp * sy * c, faceBottom)
                )
            }
            let leftShoulder = customShoulder(-idleTopX)
            let rightShoulder = customShoulder(idleTopX)

            if drawLeft {
                let leftActive = lDist >= 6.0 || physics.leftPawOnMouse || physics.leftPawTyping || leftOverridden
                if lieS < 0.78 || leftActive {
                    let lReach = min(1.0, max(0.0, (lDist - 1.0) / 10.0))
                    let lIdleEnd = CGPoint(x: seatX - idleBotX, y: idleBotY)
                    let lEnd = CGPoint(
                        x: lIdleEnd.x + (lPos.x - lIdleEnd.x) * lReach,
                        y: lIdleEnd.y + (lPos.y - lIdleEnd.y) * lReach
                    )
                    let lMid = CGPoint(
                        x: (leftShoulder.x + lEnd.x) * 0.5 - (physics.leftPawOnMouse ? 8.0 : 4.0) * lReach,
                        y: (leftShoulder.y + lEnd.y) * 0.5 - 6.0 * lReach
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
                if lieS < 0.78 || rightActive {
                    let rReach = min(1.0, max(0.0, (rDist - 1.0) / 10.0))
                    let rIdleEnd = CGPoint(x: seatX + idleBotX, y: idleBotY)
                    let rEnd = CGPoint(
                        x: rIdleEnd.x + (rPos.x - rIdleEnd.x) * rReach,
                        y: rIdleEnd.y + (rPos.y - rIdleEnd.y) * rReach
                    )
                    let rMid = CGPoint(
                        x: (rightShoulder.x + rEnd.x) * 0.5 + 4.0 * rReach,
                        y: (rightShoulder.y + rEnd.y) * 0.5 - 6.0 * rReach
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
            let cuffW: CGFloat = coat == .silverShaded ? 17.5 : (coat == .silverWuhua ? 15.8 : (coat == .tabbyMittens ? 14.6 : 15.0))
            let cuffH: CGFloat = coat == .tabbyMittens ? 19.5 : 18.0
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
                // Custom home cats (.silverWuhua, .silverShaded, .tabbyMittens):
                // Upper arm melts seamlessly from alpha=0 at shoulder into chest fur, keeping stripes & white cuffs crisp below.
                let customGrad: CGGradient? = (coat == .silverWuhua)
                    ? silverWuhuaLimbGradient
                    : (coat == .silverShaded ? silverShadedLimbGradient : tabbyMittensLimbGradient)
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
                }
                ctx.restoreGState()

                let cuff = CGMutablePath()
                let first = Int(CGFloat(steps) * (coat == .tabbyMittens ? 0.65 : 0.72))
                cuff.move(to: buf[first])
                for idx in (first + 1)..<count { cuff.addLine(to: buf[idx]) }
                for idx in stride(from: count - 1, through: first, by: -1) { cuff.addLine(to: buf[count + idx]) }
                cuff.closeSubpath()
                pawRGBA(coat).setFill(in: ctx); ctx.addPath(cuff); ctx.fillPath()
                ctx.fillEllipse(in: pawRect)

                if coat == .silverShaded && end.y < start.y - 6.0 {
                    // Crisp soft plush contour when Milkee lifts its white mitten paw up over its white chest/chin!
                    RGBA.hex(0x838A94, 0.58).setStroke(in: ctx)
                    ctx.setLineWidth(1.1)
                    ctx.setLineCap(.round)
                    ctx.strokeEllipse(in: pawRect)
                }

                if coat == .silverWuhua {
                    // Subtle soft silver-grey contour around Wuhua's snow-white arm (starting below shoulder fade) & paw
                    RGBA.hex(0x9EA4AE, 0.55).setStroke(in: ctx)
                    ctx.setLineWidth(1.1)
                    ctx.setLineCap(.round)
                    let outerBase = outlineOnLeftSide ? count : 0
                    if count > 5 {
                        ctx.move(to: buf[outerBase + 4])
                        for idx in 5..<count { ctx.addLine(to: buf[outerBase + idx]) }
                        ctx.strokePath()
                    }
                    ctx.strokeEllipse(in: pawRect)

                    // Preserve Wuhua's cute mangosteen toe-clefts at all paw positions!
                    RGBA.hex(0x9DA3AC, 0.48).setStroke(in: ctx)
                    ctx.setLineWidth(1.0)
                    ctx.setLineCap(.round)
                    for dx: CGFloat in [-2.3, 2.3] {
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
                    let cuff = CGMutablePath()
                    let first = Int(CGFloat(steps) * 0.72)
                    cuff.move(to: buf[first])
                    for idx in (first + 1)..<count { cuff.addLine(to: buf[idx]) }
                    for idx in stride(from: count - 1, through: first, by: -1) { cuff.addLine(to: buf[count + idx]) }
                    cuff.closeSubpath()
                    pawRGBA(coat).setFill(in: ctx); ctx.addPath(cuff); ctx.fillPath()
                    ctx.fillEllipse(in: pawRect)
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
        blend: CGFloat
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
        let outerRimCol: RGBA = coat == .siamese
            ? siameseOutlineRGBA
            : (coat == .silverWuhua ? RGBA.hex(0x9EA4AE, 0.50) : RGBA.hex(0x838A94, 0.52))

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
        let tailW: CGFloat = 13.0

        ctx.saveGState()
        if isDarkRim {
            blackOutlineRGBA.setStroke(in: ctx)
            ctx.setLineWidth(tailW + blackOutlineWidth * 2.0)
            ctx.setLineCap(.round)
            ctx.move(to: tRoot)
            ctx.addCurve(to: tTip, control1: tC1, control2: tC2)
            ctx.strokePath()
        }
        earTailRGBA(coat).setStroke(in: ctx)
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
            let rings = (coat == .tabbyMittens) ? tabbyTailRings : (coat == .silverWuhua ? wuhuaTailRings : silverShadedTailRings)
            let ringCol: RGBA = (coat == .tabbyMittens)
                ? RGBA.hex(0x181716, 0.85)
                : (coat == .silverWuhua ? RGBA.hex(0x888E96, 0.38) : RGBA.hex(0x6D737B, 0.48))
            ringCol.setStroke(in: ctx)
            ctx.setLineWidth(3.6)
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
            let tipCol: RGBA = (coat == .tabbyMittens)
                ? RGBA.hex(0x181716, 0.92)
                : (coat == .silverWuhua ? RGBA.hex(0x787E87, 0.48) : RGBA.hex(0x636870, 0.56))
            tipCol.setFill(in: ctx)
            let capR = tailW * 0.62
            ctx.fillEllipse(in: CGRect(x: tTip.x - capR, y: tTip.y - capR, width: capR * 2, height: capR * 2))
            ctx.restoreGState()
        }
        ctx.restoreGState()

        // 3. Soft chinchilla-grey outer back/sides cradling a big, round, ultra-fluffy snow-white belly (#FAF9F6)!
        let torsoW: CGFloat = 53.5 * breathScale
        let shoulderW: CGFloat = 45.5 * breathScale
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
        if (coat == .silverShaded || coat == .silverWuhua),
           let grad = (coat == .silverWuhua ? wuhuaBodyGradient : silverShadedBodyGradient) {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: seatX, y: torsoTopY),
                end: CGPoint(x: seatX, y: torsoBotY),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        } else if coat == .siamese, let grad = siameseBodyGradient {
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

        // Diffused silver-tipped outer flank shading along left & right sides
        if coat == .silverShaded || coat == .silverWuhua {
            RGBA.hex(0x8D929B, 0.26).setStroke(in: ctx)
            ctx.setLineWidth(5.0)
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

        // Big, round, ultra-fluffy snow-white belly (#FAF9F6) in the center!
        let bellyRx: CGFloat = 39.5 * breathScale
        let bellyRy: CGFloat = 42.0 * breathScale
        let bellyCY: CGFloat = 181.5
        if coat != .classicBlack {
            // Soft outer cream-pearl Transition Halo so white belly melts like plush cotton into silver sides
            RGBA.hex(0xF3F2EE, 0.72).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(
                x: seatX - bellyRx * 1.07,
                y: bellyCY - bellyRy * 1.05,
                width: bellyRx * 2.14,
                height: bellyRy * 2.10
            ))
            RGBA.hex(0xFAF9F6, 0.98).setFill(in: ctx)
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
        let headCenter = CGPoint(x: seatX - 1.5 + sin(t * 2.75) * 1.8, y: 118.5)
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

        // Plump chubby British Shorthair apple head resting on the fluffy chest ruff
        let hW: CGFloat = 48.0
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

        // Warm pink cheek blushes (#FF9EB5 alpha 0.42)!
        for sign: CGFloat in [-1, 1] {
            let bx = sign * 27.5
            let by: CGFloat = 8.4
            drawRadialGlow(in: ctx, center: CGPoint(x: bx, y: by), radius: 11.5, color: RGBA.hex(0xFF9EB5, 0.24))
            RGBA.hex(0xFF9EB5, 0.42).setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: bx - 7.8, y: by - 4.3, width: 15.6, height: 8.6))
        }

        // Huge round glossy boba eyes blinking sweetly at the user!
        let closure = max(0, min(1, physics.effectiveEyeClosure))
        let gaze = physics.eyeGaze.point
        for isLeft in [true, false] {
            let sign: CGFloat = isLeft ? -1.0 : 1.0
            ctx.saveGState()
            ctx.translateBy(x: sign * 17.6, y: -1.8)

            if physics.isHappyClosedEyes || closure >= 0.82 {
                // Sweet curved happy/blinking eyelids
                (coat == .classicBlack ? eyePrimaryRGBA(eyeTheme) : RGBA.hex(0x2F2D2B, 0.92)).setStroke(in: ctx)
                ctx.setLineWidth(2.4)
                ctx.setLineCap(.round)
                ctx.move(to: CGPoint(x: -11.2, y: 1.2))
                ctx.addQuadCurve(to: CGPoint(x: 11.2, y: 1.2), control: CGPoint(x: 0, y: physics.isHappyClosedEyes ? -5.2 : 5.6))
                ctx.strokePath()
            } else {
                let rx: CGFloat = 12.8
                let ry: CGFloat = 12.3
                let eyeRect = CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)

                // Crisp dark British eyeliner rim
                if coat != .classicBlack {
                    ctx.saveGState()
                    if closure > 0 {
                        ctx.clip(to: CGRect(x: -rx - 3, y: -ry - 2 + (2 * ry + 4) * closure,
                                            width: 2 * rx + 6, height: (2 * ry + 4) * (1 - closure)))
                    }
                    RGBA.hex(0x1C1D1A, 0.92).setFill(in: ctx)
                    ctx.fillEllipse(in: eyeRect.insetBy(dx: -1.5, dy: -1.4))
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

                // Huge round glossy boba pupil!
                let px = gaze.x * 2.0
                let py = gaze.y * 1.8
                let bobaR: CGFloat = 8.9
                let pupilRect = CGRect(x: px - bobaR, y: py - bobaR, width: bobaR * 2.0, height: bobaR * 2.0)
                if eyeTheme == .emeraldSilver {
                    RGBA.hex(0x6D6A49, 0.50).setFill(in: ctx)
                    ctx.fillEllipse(in: pupilRect.insetBy(dx: -1.2, dy: -1.2))
                }
                catBlackRGBA.setFill(in: ctx)
                ctx.fillEllipse(in: pupilRect)

                // Twin glossy boba catchlights + watery lower gleam!
                ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.96)
                ctx.fillEllipse(in: CGRect(x: px - 5.2, y: py - 5.8, width: 4.8, height: 4.6))
                ctx.setFillColor(red: 1.0, green: 0.98, blue: 0.99, alpha: 0.72)
                ctx.fillEllipse(in: CGRect(x: px + 2.2, y: py + 2.0, width: 2.5, height: 2.5))
                ctx.restoreGState()
            }
            ctx.restoreGState()
        }

        // Terracotta-rose nose + sweet `:3` smile!
        let nosePath = CGMutablePath()
        nosePath.move(to: CGPoint(x: -2.8, y: 7.4))
        nosePath.addQuadCurve(to: CGPoint(x: 2.8, y: 7.4), control: CGPoint(x: 0, y: 6.7))
        nosePath.addQuadCurve(to: CGPoint(x: 0, y: 10.6), control: CGPoint(x: 2.2, y: 9.6))
        nosePath.addQuadCurve(to: CGPoint(x: -2.8, y: 7.4), control: CGPoint(x: -2.2, y: 9.6))
        nosePath.closeSubpath()
        (coat == .classicBlack ? RGBA(0.18, 0.13, 0.13, 0.95) : RGBA.hex(0xCE7272)).setFill(in: ctx)
        ctx.addPath(nosePath)
        ctx.fillPath()
        if coat != .classicBlack {
            RGBA.hex(0x36393E, 0.85).setStroke(in: ctx)
            ctx.setLineWidth(0.92)
            ctx.addPath(nosePath)
            ctx.strokePath()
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
        let whiskerCol: RGBA = (coat == .classicBlack || coat == .tabbyMittens)
            ? RGBA(0.96, 0.97, 0.97, 0.82)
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
        ctx.restoreGState() // End tilted head space

        // Optional 2.5D Music Headphones if system music is playing while belly-up!
        if physics.musicHeadphoneIntensity.value > 0.02 {
            ctx.saveGState()
            ctx.translateBy(x: headCenter.x, y: headCenter.y)
            ctx.rotate(by: headRoll - physics.headTilt.value)
            ctx.translateBy(x: -headCenter.x, y: -headCenter.y)
            drawHeadphones(in: ctx, center: headCenter, physics: physics, eyeTheme: eyeTheme, coat: coat)
            ctx.restoreGState()
        }

        // 5. All 4 snow-white mitten paws curled up in the air with pink toe-beans (#F4A6B8),
        //    gently paddling/wiggling out of phase (sin(physics.time * 6.5))!
        let pawFill = (coat == .classicBlack) ? catBlackRGBA : RGBA.hex(0xFAF9F6)
        let pawRim = isDarkRim ? blackOutlineRGBA : RGBA.hex(0x838A94, 0.58)
        let beanPink = RGBA.hex(0xF4A6B8, 0.95)
        let beanShade = RGBA.hex(0xDE8398, 0.55)
        let padPhase = t * 6.5

        // 5a. Front "bunny paws / 兔兔手" folded adorably inward on left & right of upper chest
        for isLeft in [true, false] {
            let sign: CGFloat = isLeft ? -1.0 : 1.0
            let wave = sin(padPhase + (isLeft ? 0.0 : .pi))
            let shoulderPt = CGPoint(x: seatX + sign * 42.0, y: 152.0)
            let wristPt = CGPoint(x: seatX + sign * 28.5, y: 155.5 + wave * 4.4)

            ctx.saveGState()
            // Short plush chinchilla-silver foreleg curving inward from shoulder
            limbRGBA(coat).setStroke(in: ctx)
            ctx.setLineWidth(15.5)
            ctx.setLineCap(.round)
            ctx.move(to: shoulderPt)
            ctx.addQuadCurve(
                to: wristPt,
                control: CGPoint(x: seatX + sign * 39.0, y: 147.5 + wave * 2.2)
            )
            ctx.strokePath()

            // Curled snow-white bunny mitten paw showing pink toe-beans!
            ctx.translateBy(x: wristPt.x, y: wristPt.y)
            ctx.rotate(by: sign * (-0.28 + wave * 0.13))

            let mittenRect = CGRect(x: -9.6, y: -7.8, width: 19.2, height: 16.4)
            pawFill.setFill(in: ctx)
            ctx.fillEllipse(in: mittenRect)
            pawRim.setStroke(in: ctx)
            ctx.setLineWidth(isDarkRim ? 1.5 : 1.05)
            ctx.strokeEllipse(in: mittenRect)

            // Cute pink palm pad + 3 plump pink toe-beans (#F4A6B8)!
            beanShade.setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -3.3, y: -0.4, width: 6.6, height: 4.8))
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
            let haunchPt = CGPoint(x: seatX + sign * 38.5, y: 214.0)
            let footPt = CGPoint(x: seatX + sign * 35.5, y: 207.0 + kick * 4.0)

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

            // Signature pink hind toe-beans (#F4A6B8): plump central pad + 4 oval toe beans!
            beanShade.setFill(in: ctx)
            ctx.fillEllipse(in: CGRect(x: -4.1, y: 0.8, width: 8.2, height: 6.0))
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

        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        RGBA.hex(0xC8564D, 0.55).setStroke(in: ctx)
        ctx.setLineWidth(3.1 * popScale)
        ctx.addPath(threadPath)
        ctx.strokePath()

        RGBA.hex(0xF27D72, 0.96).setStroke(in: ctx)
        ctx.setLineWidth(2.1 * popScale)
        ctx.addPath(threadPath)
        ctx.strokePath()

        RGBA.hex(0xFFB3A7, 0.68).setStroke(in: ctx)
        ctx.setLineWidth(0.85 * popScale)
        ctx.addPath(threadPath)
        ctx.strokePath()

        // 3. Rich coral-pink sphere with rotated crossing yarn-strand bundles
        ctx.saveGState()
        ctx.translateBy(x: pos.x, y: pos.y)
        ctx.scaleBy(x: popScale, y: popScale)

        let ballRect = CGRect(x: -r, y: -r, width: r * 2.0, height: r * 2.0)
        let ballPath = CGPath(ellipseIn: ballRect, transform: nil)

        ctx.saveGState()
        ctx.addPath(ballPath)
        ctx.clip()

        if let grad = yarnBallGradient {
            ctx.drawRadialGradient(
                grad,
                startCenter: CGPoint(x: -r * 0.34, y: -r * 0.36),
                startRadius: 0.6,
                endCenter: CGPoint(x: r * 0.14, y: r * 0.16),
                endRadius: r * 1.18,
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        } else {
            RGBA.hex(0xF27D72).setFill(in: ctx)
            ctx.fill(ballRect)
        }

        // Rotated yarn-strand curves in 3 crossing bundles so the ball visibly rolls
        ctx.saveGState()
        ctx.rotate(by: physics.yarnBallSpin)
        ctx.setLineCap(.round)
        let bundleAngles: [CGFloat] = [0.22, 1.28, 2.34]
        let strandOffsets: [CGFloat] = [-5.2, 0.0, 5.2]
        for angle in bundleAngles {
            ctx.saveGState()
            ctx.rotate(by: angle)
            for offset in strandOffsets {
                let strand = CGMutablePath()
                strand.move(to: CGPoint(x: -r * 1.18, y: offset - 2.4))
                strand.addQuadCurve(
                    to: CGPoint(x: r * 1.18, y: offset + 2.4),
                    control: CGPoint(x: 0, y: offset + 5.0)
                )
                RGBA.hex(0xB8473F, 0.48).setStroke(in: ctx)
                ctx.setLineWidth(2.15)
                ctx.addPath(strand)
                ctx.strokePath()

                let highlight = CGMutablePath()
                highlight.move(to: CGPoint(x: -r * 1.18, y: offset - 3.1))
                highlight.addQuadCurve(
                    to: CGPoint(x: r * 1.18, y: offset + 1.7),
                    control: CGPoint(x: 0, y: offset + 4.2)
                )
                RGBA.hex(0xFFD0C7, 0.56).setStroke(in: ctx)
                ctx.setLineWidth(0.95)
                ctx.addPath(highlight)
                ctx.strokePath()
            }
            ctx.restoreGState()
        }
        ctx.restoreGState()

        // Anchored upper-left soft peach sheen so 3D lighting stays consistent as yarn spins
        RGBA.hex(0xFFE4DE, 0.30).setFill(in: ctx)
        ctx.fillEllipse(in: CGRect(x: -r * 0.68, y: -r * 0.72, width: r * 0.76, height: r * 0.46))

        ctx.restoreGState()

        // Crisp deeper coral rim outline
        RGBA.hex(0xC8564D, 0.80).setStroke(in: ctx)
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
