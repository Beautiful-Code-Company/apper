import SwiftUI
import UIKit

/// Colours. Every colour has a light and a dark version and follows the phone's setting.
///
/// - `ink`: text, icons, primary buttons. Near-black in light mode, near-white in dark mode.
/// - `inkInverse`: text on top of `ink` (the label inside a primary button).
/// - `secondaryInk`, `tertiaryInk`: less important text.
/// - `background`, `surface`, `surfaceRaised`: the same greys as Apple's grouped lists,
///   so custom screens and system lists look like one app.
/// - `hairline`: thin lines and outlines.
/// - `signal`: the one red. Only for what is active, live, selected or the brand dot.
///   Never for decoration and never for large areas.
public extension Color {
    static let kInk = Color(light: 0x111111, dark: 0xF4F4F4)
    static let kInkInverse = Color(light: 0xFFFFFF, dark: 0x0A0A0A)
    static let kSecondaryInk = Color(light: 0x6E6E73, dark: 0x98989F)
    static let kTertiaryInk = Color(light: 0xA1A1A6, dark: 0x636366)

    static let kBackground = Color(uiColor: .systemGroupedBackground)
    static let kSurface = Color(uiColor: .secondarySystemGroupedBackground)
    static let kSurfaceRaised = Color(uiColor: .tertiarySystemGroupedBackground)

    static let kHairline = Color(light: 0x000000, lightAlpha: 0.12, dark: 0xFFFFFF, darkAlpha: 0.16)
    /// A very light fill, for a row or field that is "on" (for example a finished set).
    static let kFill = Color(light: 0x000000, lightAlpha: 0.05, dark: 0xFFFFFF, darkAlpha: 0.08)

    /// Signal red. The brand colour.
    static let kSignal = Color(light: 0xE5281E, dark: 0xFF453A)
}

public extension Color {
    /// A colour that switches between light and dark mode. Hex as 0xRRGGBB.
    init(light: UInt32, lightAlpha: Double = 1, dark: UInt32, darkAlpha: Double = 1) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(kHex: dark, alpha: darkAlpha)
                : UIColor(kHex: light, alpha: lightAlpha)
        })
    }
}

public extension UIColor {
    convenience init(kHex hex: UInt32, alpha: Double = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: CGFloat(alpha)
        )
    }
}
