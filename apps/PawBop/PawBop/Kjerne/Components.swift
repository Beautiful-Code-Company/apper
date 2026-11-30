import SwiftUI

// MARK: - Signal dot

/// The red dot. The brand mark of every app: it sits in the same corner of every app icon,
/// and inside the apps it marks what is live or active (a running timer, "Pro", a selection).
/// Use at most one per screen.
public struct KSignalDot: View {
    var size: CGFloat
    var pulsing: Bool
    @State private var dimmed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(size: CGFloat = Kjerne.Size.dot, pulsing: Bool = false) {
        self.size = size
        self.pulsing = pulsing
    }

    public var body: some View {
        Circle()
            .fill(Color.kSignal)
            .frame(width: size, height: size)
            .opacity(dimmed ? 0.3 : 1)
            .onAppear {
                guard pulsing && !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                    dimmed = true
                }
            }
            .accessibilityHidden(true)
    }
}

// MARK: - Section label

/// Small uppercase mono label above a group of content. Optional red dot in front
/// when the section is live (for example "● REST").
public struct KSectionLabel: View {
    let text: Text
    var showsDot: Bool

    public init(_ key: LocalizedStringKey, showsDot: Bool = false) {
        self.text = Text(key)
        self.showsDot = showsDot
    }

    public init(verbatim: String, showsDot: Bool = false) {
        self.text = Text(verbatim: verbatim)
        self.showsDot = showsDot
    }

    public var body: some View {
        HStack(spacing: Kjerne.Space.xs) {
            if showsDot { KSignalDot(size: 6) }
            text.kEyebrow()
        }
    }
}

// MARK: - Badge

/// A small tag such as "PRO" or "BEST VALUE". Outline by default; `.signal` fills it red.
public struct KBadge: View {
    public enum Style { case outline, signal }
    let text: Text
    var style: Style

    public init(_ key: LocalizedStringKey, style: Style = .outline) {
        self.text = Text(key)
        self.style = style
    }

    public init(verbatim: String, style: Style = .outline) {
        self.text = Text(verbatim: verbatim)
        self.style = style
    }

    public var body: some View {
        text
            .font(Font.system(.caption2, design: .default).weight(.semibold))
            .textCase(.uppercase)
            .tracking(0.8)
            .foregroundStyle(style == .signal ? Color.white : Color.kInk)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(style == .signal ? Color.kSignal : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .strokeBorder(style == .signal ? Color.clear : Color.kHairline, lineWidth: Kjerne.Stroke.regular)
            )
    }
}

// MARK: - Card

public extension View {
    /// Places content on a surface with the standard radius. No shadow.
    func kCard(padding: CGFloat = Kjerne.Space.m) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous)
                    .fill(Color.kSurface)
            )
    }

    /// The standard screen background for custom (non-list) screens.
    func kScreenBackground() -> some View {
        background(Color.kBackground.ignoresSafeArea())
    }
}

// MARK: - Hairline

/// A thin divider line.
public struct KHairline: View {
    public init() {}
    public var body: some View {
        Rectangle()
            .fill(Color.kHairline)
            .frame(height: Kjerne.Stroke.hairline)
            .accessibilityHidden(true)
    }
}

// MARK: - App mark

/// The app's own icon inside the app (paywall, lock screen, about).
/// Expects an image set in the asset catalog, by default named "AppMark",
/// containing the same 1024 × 1024 picture as the app icon.
public struct KAppMark: View {
    var imageName: String
    var size: CGFloat

    public init(_ imageName: String = "AppMark", size: CGFloat = 72) {
        self.imageName = imageName
        self.size = size
    }

    public var body: some View {
        Image(imageName)
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: Kjerne.Radius.appMark(size: size), style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Kjerne.Radius.appMark(size: size), style: .continuous)
                    .strokeBorder(Color.kHairline, lineWidth: Kjerne.Stroke.hairline)
            )
            .accessibilityHidden(true)
    }
}

// MARK: - Screen header

/// The top of a custom screen such as the paywall: app mark, eyebrow, title, subtitle.
/// Left-aligned, like Apple's own product pages.
public struct KScreenHeader: View {
    var markName: String?
    let eyebrow: Text?
    let title: Text
    let subtitle: Text?

    public init(
        mark: String? = "AppMark",
        eyebrow: LocalizedStringKey? = nil,
        title: LocalizedStringKey,
        subtitle: LocalizedStringKey? = nil
    ) {
        self.markName = mark
        self.eyebrow = eyebrow.map { Text($0) }
        self.title = Text(title)
        self.subtitle = subtitle.map { Text($0) }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            if let markName {
                KAppMark(markName, size: 64)
                    .padding(.bottom, Kjerne.Space.xs)
            }
            if let eyebrow {
                HStack(spacing: Kjerne.Space.xs) {
                    KSignalDot(size: 6)
                    eyebrow.kEyebrow()
                }
            }
            title
                .font(KFont.display)
                .foregroundStyle(Color.kInk)
                .fixedSize(horizontal: false, vertical: true)
            if let subtitle {
                subtitle
                    .font(.title3)
                    .foregroundStyle(Color.kSecondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Feature list

/// One line in a list of what you get. Monochrome symbol, plain text.
public struct KFeatureRow: View {
    let icon: String
    let text: Text

    public init(icon: String, text: LocalizedStringKey) {
        self.icon = icon
        self.text = Text(text)
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Kjerne.Space.s) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(Color.kInk)
                .frame(width: 24)
            text
                .font(KFont.body)
                .foregroundStyle(Color.kInk)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.vertical, Kjerne.Space.s)
    }
}

/// Feature rows separated by hairlines, on a card.
public struct KFeatureList<Content: View>: View {
    let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content
        }
        .padding(.horizontal, Kjerne.Space.m)
        .padding(.vertical, Kjerne.Space.xxs)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous)
                .fill(Color.kSurface)
        )
    }
}

// MARK: - Plan option

/// A selectable price option on a paywall. Texts are verbatim because they come
/// from the App Store already translated.
public struct KPlanOption: View {
    let title: String
    let detail: String?
    let price: String
    let period: String?
    let badge: String?
    let isSelected: Bool
    let action: () -> Void

    public init(
        title: String,
        detail: String? = nil,
        price: String,
        period: String? = nil,
        badge: String? = nil,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.detail = detail
        self.price = price
        self.period = period
        self.badge = badge
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: Kjerne.Space.s) {
                ZStack {
                    Circle()
                        .strokeBorder(isSelected ? Color.kInk : Color.kTertiaryInk, lineWidth: Kjerne.Stroke.selected)
                        .frame(width: 22, height: 22)
                    if isSelected {
                        Circle()
                            .fill(Color.kSignal)
                            .frame(width: 10, height: 10)
                    }
                }
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: Kjerne.Space.xs) {
                        Text(verbatim: title)
                            .font(KFont.headline)
                        if let badge {
                            KBadge(verbatim: badge)
                        }
                    }
                    if let detail {
                        Text(verbatim: detail)
                            .font(KFont.secondary)
                            .foregroundStyle(Color.kSecondaryInk)
                    }
                }
                Spacer(minLength: Kjerne.Space.xs)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(verbatim: price)
                        .font(Font.system(.headline, design: .default))
                    if let period {
                        Text(verbatim: period)
                            .font(KFont.numberSmall)
                            .foregroundStyle(Color.kSecondaryInk)
                    }
                }
            }
            .foregroundStyle(Color.kInk)
            .padding(Kjerne.Space.m)
            .background(
                RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous)
                    .fill(Color.kSurface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous)
                    .strokeBorder(isSelected ? Color.kInk : Color.kHairline,
                                  lineWidth: isSelected ? Kjerne.Stroke.selected : Kjerne.Stroke.regular)
            )
            .contentShape(RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Metric

/// A number with a label under it, for summaries ("42 min", "12 sets").
public struct KMetric: View {
    let value: String
    let label: Text

    public init(value: String, label: LocalizedStringKey) {
        self.value = value
        self.label = Text(label)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.xxs) {
            Text(verbatim: value)
                .font(Font.system(.title2, design: .default).weight(.medium))
                .foregroundStyle(Color.kInk)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            label.kEyebrow()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Fine print

public extension View {
    /// Small grey text under a purchase button.
    func kFinePrint() -> some View {
        self
            .font(KFont.footnote)
            .foregroundStyle(Color.kSecondaryInk)
            .fixedSize(horizontal: false, vertical: true)
    }
}
