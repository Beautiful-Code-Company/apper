import SwiftUI

/// Type. Two families only, both built into iOS, both follow the user's text size:
/// - SF Pro (the normal system font) for everything people read.
/// - SF Mono for numbers that change (timers, weights, counters, prices in lists)
///   and for small uppercase labels ("eyebrows"). This is the Nothing-like signature.
///
/// Weights: regular for body, semibold for emphasis, bold only for big titles.
public enum KFont {
    /// Big title on custom screens (paywall, lock screen).
    public static let display = Font.largeTitle.weight(.bold)
    /// Title of a section or card.
    public static let title = Font.title2.weight(.semibold)
    /// Row titles and button labels.
    public static let headline = Font.headline
    /// Normal reading text.
    public static let body = Font.body
    /// Supporting text.
    public static let secondary = Font.subheadline
    /// Small print.
    public static let footnote = Font.footnote

    /// Small uppercase label. Use with `.kEyebrow()` which also sets case and spacing.
    public static let eyebrow = Font.system(.caption, design: .default).weight(.medium)
    /// Numbers in rows and tables.
    public static let number = Font.system(.body, design: .default)
    /// Small numbers (secondary info in rows).
    public static let numberSmall = Font.system(.caption, design: .default)
    /// A big number on its own (a timer, a total).
    public static let numberLarge = Font.system(.largeTitle, design: .default).weight(.medium)
}

public extension View {
    /// Small uppercase mono label, for section labels, tags and status. Example: "PRO", "REST".
    func kEyebrow(_ color: Color = .kSecondaryInk) -> some View {
        self
            .font(KFont.eyebrow)
            .textCase(.uppercase)
            .tracking(1.2)
            .foregroundStyle(color)
    }
}
