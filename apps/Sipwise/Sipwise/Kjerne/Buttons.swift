import SwiftUI

/// The three buttons. Use these instead of `.borderedProminent`/`.bordered`.
///
/// - Primary: filled with ink. One per screen, for the main action.
/// - Secondary: hairline outline. For a second action next to a primary.
/// - Quiet: text only, ink. For "Restore purchases", "Terms" and similar.
public struct KPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    var fullWidth: Bool

    public init(fullWidth: Bool = true) {
        self.fullWidth = fullWidth
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(KFont.headline)
            .foregroundStyle(Color.kInkInverse)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .frame(minHeight: fullWidth ? Kjerne.Size.buttonHeight : Kjerne.Size.tapTarget)
            .padding(.horizontal, fullWidth ? Kjerne.Space.m : Kjerne.Space.m)
            .background(
                RoundedRectangle(cornerRadius: fullWidth ? Kjerne.Radius.large : Kjerne.Radius.medium, style: .continuous)
                    .fill(Color.kInk)
            )
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.35)
            .contentShape(RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous))
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

public struct KSecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    var fullWidth: Bool

    public init(fullWidth: Bool = true) {
        self.fullWidth = fullWidth
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(KFont.headline)
            .foregroundStyle(Color.kInk)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .frame(minHeight: fullWidth ? Kjerne.Size.buttonHeight : Kjerne.Size.tapTarget)
            .padding(.horizontal, Kjerne.Space.m)
            .background(
                RoundedRectangle(cornerRadius: fullWidth ? Kjerne.Radius.large : Kjerne.Radius.medium, style: .continuous)
                    .fill(configuration.isPressed ? Color.kFill : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: fullWidth ? Kjerne.Radius.large : Kjerne.Radius.medium, style: .continuous)
                    .strokeBorder(Color.kHairline, lineWidth: Kjerne.Stroke.regular)
            )
            .opacity(isEnabled ? 1 : 0.35)
            .contentShape(RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous))
    }
}

public struct KQuietButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(KFont.footnote.weight(.medium))
            .foregroundStyle(Color.kInk)
            .opacity(isEnabled ? (configuration.isPressed ? 0.5 : 1) : 0.35)
            .frame(minHeight: Kjerne.Size.tapTarget)
            .contentShape(Rectangle())
    }
}

public extension ButtonStyle where Self == KPrimaryButtonStyle {
    /// Filled ink button, full width.
    static var kPrimary: KPrimaryButtonStyle { KPrimaryButtonStyle() }
    /// Filled ink button, as wide as its label.
    static var kPrimaryCompact: KPrimaryButtonStyle { KPrimaryButtonStyle(fullWidth: false) }
}

public extension ButtonStyle where Self == KSecondaryButtonStyle {
    /// Outlined button, full width.
    static var kSecondary: KSecondaryButtonStyle { KSecondaryButtonStyle() }
    /// Outlined button, as wide as its label.
    static var kSecondaryCompact: KSecondaryButtonStyle { KSecondaryButtonStyle(fullWidth: false) }
}

public extension ButtonStyle where Self == KQuietButtonStyle {
    /// Text-only button for small links.
    static var kQuiet: KQuietButtonStyle { KQuietButtonStyle() }
}
