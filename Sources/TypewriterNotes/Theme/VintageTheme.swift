import AppKit
import SwiftUI
import TypewriterNotesCore

public enum VintageTheme {
    // Desk, Cast-Iron & Brass Hardware Palette
    public static let deskBackground = Color(red: 0.105, green: 0.090, blue: 0.078)
    public static let cabinetSidebarBg = Color(red: 0.130, green: 0.112, blue: 0.096)
    public static let indexDrawerBg = Color(red: 0.165, green: 0.142, blue: 0.122)
    public static let cardSurface = Color(red: 0.205, green: 0.176, blue: 0.150)
    public static let cardSelectedSurface = Color(red: 0.275, green: 0.232, blue: 0.188)
    public static let hardwareBorder = Color(red: 0.30, green: 0.25, blue: 0.20)
    public static let platenRubber = Color(red: 0.14, green: 0.13, blue: 0.125)

    // Metals & Accents
    public static let agedBrass = Color(red: 0.78, green: 0.61, blue: 0.29)
    public static let brightBrass = Color(red: 0.89, green: 0.73, blue: 0.40)
    public static let tarnishedSteel = Color(red: 0.58, green: 0.55, blue: 0.50)
    public static let ribbonRedAccent = Color(red: 0.74, green: 0.22, blue: 0.20)

    // UI Typography on dark walnut/iron surfaces
    public static let creamText = Color(red: 0.93, green: 0.88, blue: 0.78)
    public static let warmMutedText = Color(red: 0.68, green: 0.62, blue: 0.53)
    public static let subtleText = Color(red: 0.50, green: 0.45, blue: 0.38)

    public struct PaperPalette {
        public let background: Color
        public let nsBackground: NSColor
        public let inkBlack: NSColor
        public let inkRed: NSColor
        public let titleColor: Color
        public let placeholderColor: Color
        public let ruledLineColor: Color
        public let marginRuleColor: Color
        public let grainOpacity: Double
        public let shadowColor: Color
    }

    public static func paperPalette(for style: PaperStyle) -> PaperPalette {
        switch style {
        case .cottonIvory:
            return PaperPalette(
                background: Color(red: 0.961, green: 0.933, blue: 0.867),
                nsBackground: NSColor(calibratedRed: 0.961, green: 0.933, blue: 0.867, alpha: 1.0),
                inkBlack: NSColor(calibratedRed: 0.125, green: 0.110, blue: 0.095, alpha: 1.0),
                inkRed: NSColor(calibratedRed: 0.64, green: 0.16, blue: 0.15, alpha: 1.0),
                titleColor: Color(red: 0.11, green: 0.095, blue: 0.08),
                placeholderColor: Color(red: 0.55, green: 0.50, blue: 0.42),
                ruledLineColor: Color(red: 0.74, green: 0.69, blue: 0.58).opacity(0.35),
                marginRuleColor: Color(red: 0.72, green: 0.28, blue: 0.24).opacity(0.32),
                grainOpacity: 0.035,
                shadowColor: Color.black.opacity(0.55)
            )
        case .agedParchment:
            return PaperPalette(
                background: Color(red: 0.914, green: 0.855, blue: 0.733),
                nsBackground: NSColor(calibratedRed: 0.914, green: 0.855, blue: 0.733, alpha: 1.0),
                inkBlack: NSColor(calibratedRed: 0.16, green: 0.125, blue: 0.095, alpha: 1.0),
                inkRed: NSColor(calibratedRed: 0.61, green: 0.15, blue: 0.13, alpha: 1.0),
                titleColor: Color(red: 0.15, green: 0.115, blue: 0.085),
                placeholderColor: Color(red: 0.52, green: 0.44, blue: 0.34),
                ruledLineColor: Color(red: 0.65, green: 0.56, blue: 0.42).opacity(0.32),
                marginRuleColor: Color(red: 0.68, green: 0.25, blue: 0.20).opacity(0.32),
                grainOpacity: 0.055,
                shadowColor: Color.black.opacity(0.6)
            )
        case .ruledLedger:
            return PaperPalette(
                background: Color(red: 0.953, green: 0.929, blue: 0.875),
                nsBackground: NSColor(calibratedRed: 0.953, green: 0.929, blue: 0.875, alpha: 1.0),
                inkBlack: NSColor(calibratedRed: 0.12, green: 0.115, blue: 0.11, alpha: 1.0),
                inkRed: NSColor(calibratedRed: 0.66, green: 0.15, blue: 0.15, alpha: 1.0),
                titleColor: Color(red: 0.12, green: 0.11, blue: 0.10),
                placeholderColor: Color(red: 0.54, green: 0.50, blue: 0.43),
                ruledLineColor: Color(red: 0.36, green: 0.49, blue: 0.56).opacity(0.26),
                marginRuleColor: Color(red: 0.74, green: 0.25, blue: 0.23).opacity(0.38),
                grainOpacity: 0.03,
                shadowColor: Color.black.opacity(0.55)
            )
        case .legalYellow:
            return PaperPalette(
                background: Color(red: 0.957, green: 0.910, blue: 0.690),
                nsBackground: NSColor(calibratedRed: 0.957, green: 0.910, blue: 0.690, alpha: 1.0),
                inkBlack: NSColor(calibratedRed: 0.13, green: 0.12, blue: 0.10, alpha: 1.0),
                inkRed: NSColor(calibratedRed: 0.68, green: 0.14, blue: 0.14, alpha: 1.0),
                titleColor: Color(red: 0.13, green: 0.12, blue: 0.09),
                placeholderColor: Color(red: 0.54, green: 0.48, blue: 0.30),
                ruledLineColor: Color(red: 0.34, green: 0.48, blue: 0.58).opacity(0.28),
                marginRuleColor: Color(red: 0.76, green: 0.24, blue: 0.22).opacity(0.42),
                grainOpacity: 0.035,
                shadowColor: Color.black.opacity(0.55)
            )
        case .carbonNight:
            return PaperPalette(
                background: Color(red: 0.145, green: 0.135, blue: 0.125),
                nsBackground: NSColor(calibratedRed: 0.145, green: 0.135, blue: 0.125, alpha: 1.0),
                inkBlack: NSColor(calibratedRed: 0.92, green: 0.87, blue: 0.76, alpha: 1.0),
                inkRed: NSColor(calibratedRed: 0.88, green: 0.40, blue: 0.36, alpha: 1.0),
                titleColor: Color(red: 0.93, green: 0.88, blue: 0.78),
                placeholderColor: Color(red: 0.55, green: 0.50, blue: 0.43),
                ruledLineColor: Color(red: 0.45, green: 0.40, blue: 0.34).opacity(0.25),
                marginRuleColor: Color(red: 0.76, green: 0.32, blue: 0.28).opacity(0.32),
                grainOpacity: 0.04,
                shadowColor: Color.black.opacity(0.75)
            )
        }
    }

    public static func nsFont(choice: TypewriterFontChoice, size: CGFloat, bold: Bool = false, italic: Bool = false) -> NSFont {
        let base = NSFont(name: choice.familyName, size: size)
            ?? NSFont.monospacedSystemFont(ofSize: size, weight: .regular)
        var traits: NSFontTraitMask = []
        if bold { traits.insert(.boldFontMask) }
        if italic { traits.insert(.italicFontMask) }
        if traits.isEmpty { return base }
        return NSFontManager.shared.convert(base, toHaveTrait: traits)
    }

    public static func swiftUIFont(choice: TypewriterFontChoice, size: CGFloat, weight: Font.Weight = .regular) -> Font {
        Font.custom(choice.familyName, size: size).weight(weight)
    }
}
