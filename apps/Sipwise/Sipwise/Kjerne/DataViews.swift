import SwiftUI

// Components for numbers, progress and choices. Inspired by Nothing's dot-matrix
// numbers and concentric rings, kept monochrome with the one signal red.

// MARK: - Track colour

public extension Color {
    /// The empty part of rings, bars and tracks.
    static let kTrack = Color(light: 0x000000, lightAlpha: 0.08, dark: 0xFFFFFF, darkAlpha: 0.12)
}

// MARK: - Dot-matrix number

/// A number drawn as a grid of dots (5 × 7 per digit), like Nothing's displays.
/// Use for one important number per card: a timer, a count, a total.
/// Supports 0–9 and the characters : / . , - + × and space. Other characters become a space.
/// Grows with the user's text size. Read aloud as the plain text.
public struct KDotNumber: View {
    let text: String
    var dot: CGFloat
    var color: Color
    @ScaledMetric(relativeTo: .largeTitle) private var scale: CGFloat = 1

    /// - Parameters:
    ///   - text: what to show, for example "1:30" or "3/5".
    ///   - dot: diameter of one dot at default text size. 3 is a large number, 2 is small.
    public init(_ text: String, dot: CGFloat = 3, color: Color = .kInk) {
        self.text = text
        self.dot = dot
        self.color = color
    }

    private var glyphs: [[String]] {
        text.map { KDotFont.glyph(for: $0) }
    }

    private var columns: Int {
        let g = glyphs
        let widths = g.reduce(0) { $0 + ($1.first?.count ?? 0) }
        return widths + max(g.count - 1, 0)
    }

    public var body: some View {
        let d = dot * scale
        let pitch = d * 1.45
        let cols = columns
        Canvas { context, _ in
            var x = 0
            for glyph in glyphs {
                let width = glyph.first?.count ?? 0
                for (row, line) in glyph.enumerated() {
                    for (col, ch) in line.enumerated() where ch == "#" {
                        let rect = CGRect(
                            x: CGFloat(x + col) * pitch,
                            y: CGFloat(row) * pitch,
                            width: d,
                            height: d
                        )
                        context.fill(Path(ellipseIn: rect), with: .color(color))
                    }
                }
                x += width + 1
            }
        }
        .frame(width: max(CGFloat(cols) * pitch - (pitch - d), 0), height: 7 * pitch - (pitch - d))
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: text))
    }
}

enum KDotFont {
    static func glyph(for ch: Character) -> [String] {
        table[ch] ?? table[" "]!
    }

    static let table: [Character: [String]] = [
        "0": [" ### ", "#   #", "#   #", "#   #", "#   #", "#   #", " ### "],
        "1": ["  #  ", " ##  ", "  #  ", "  #  ", "  #  ", "  #  ", " ### "],
        "2": [" ### ", "#   #", "    #", "   # ", "  #  ", " #   ", "#####"],
        "3": ["#####", "   # ", "  #  ", "   # ", "    #", "#   #", " ### "],
        "4": ["   # ", "  ## ", " # # ", "#  # ", "#####", "   # ", "   # "],
        "5": ["#####", "#    ", "#### ", "    #", "    #", "#   #", " ### "],
        "6": ["  ## ", " #   ", "#    ", "#### ", "#   #", "#   #", " ### "],
        "7": ["#####", "    #", "   # ", "  #  ", " #   ", " #   ", " #   "],
        "8": [" ### ", "#   #", "#   #", " ### ", "#   #", "#   #", " ### "],
        "9": [" ### ", "#   #", "#   #", " ####", "    #", "   # ", " ##  "],
        ":": [" ", " ", "#", " ", "#", " ", " "],
        ".": [" ", " ", " ", " ", " ", " ", "#"],
        ",": [" ", " ", " ", " ", " ", " ", "#"],
        "/": ["    #", "    #", "   # ", "  #  ", " #   ", "#    ", "#    "],
        "-": ["   ", "   ", "   ", "###", "   ", "   ", "   "],
        "+": ["     ", "  #  ", "  #  ", "#####", "  #  ", "  #  ", "     "],
        "×": ["     ", "#   #", " # # ", "  #  ", " # # ", "#   #", "     "],
        " ": ["  ", "  ", "  ", "  ", "  ", "  ", "  "],
    ]
}

// MARK: - Segmented control

/// A pill-shaped segmented control. The selected segment is filled with ink.
/// Use for switching a view between a few periods or modes (Week / Month / Year).
public struct KSegmented<Value: Hashable>: View {
    @Binding var selection: Value
    let options: [Value]
    let label: (Value) -> Text
    @Namespace private var ns

    public init(selection: Binding<Value>, options: [Value], label: @escaping (Value) -> Text) {
        self._selection = selection
        self.options = options
        self.label = label
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.self) { option in
                let isSelected = option == selection
                Button {
                    guard !isSelected else { return }
                    KHaptics.select()
                    withAnimation(.snappy(duration: 0.25)) { selection = option }
                } label: {
                    label(option)
                        .font(KFont.secondary.weight(isSelected ? .semibold : .regular))
                        .foregroundStyle(isSelected ? Color.kInkInverse : Color.kSecondaryInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(Color.kInk)
                                    .matchedGeometryEffect(id: "selected", in: ns)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Capsule().fill(Color.kSurface))
    }
}

// MARK: - Rings

/// Concentric progress rings, outer first. Each ring starts at the top with a dot
/// in its colour, so the colour is visible even at zero.
/// Default colours: signal, ink, secondary ink. Values are 0...1 (more is capped).
public struct KRings: View {
    let values: [Double]
    let colors: [Color]
    var lineWidth: CGFloat
    var gap: CGFloat

    public init(
        _ values: [Double],
        colors: [Color] = [.kSignal, .kInk, .kSecondaryInk],
        lineWidth: CGFloat = 14,
        gap: CGFloat = 4
    ) {
        self.values = values
        self.colors = colors
        self.lineWidth = lineWidth
        self.gap = gap
    }

    public var body: some View {
        ZStack {
            ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                let inset = CGFloat(index) * (lineWidth + gap)
                let color = colors[index % max(colors.count, 1)]
                KRing(value: value, color: color, lineWidth: lineWidth)
                    .padding(inset)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement()
        .accessibilityValue(Text(verbatim: values.map { "\(Int((min(max($0, 0), 1)) * 100)) %" }.joined(separator: ", ")))
    }
}

/// One progress ring with a round cap and a start dot.
public struct KRing: View {
    let value: Double
    let color: Color
    var lineWidth: CGFloat

    public init(value: Double, color: Color = .kSignal, lineWidth: CGFloat = 14) {
        self.value = value
        self.color = color
        self.lineWidth = lineWidth
    }

    public var body: some View {
        let clamped = min(max(value, 0), 1)
        ZStack {
            Circle()
                .inset(by: lineWidth / 2)
                .stroke(Color.kTrack, lineWidth: lineWidth)
            Circle()
                .inset(by: lineWidth / 2)
                .trim(from: 0, to: clamped)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.6), value: clamped)
            GeometryReader { geo in
                Circle()
                    .fill(color)
                    .frame(width: lineWidth, height: lineWidth)
                    .position(x: geo.size.width / 2, y: lineWidth / 2)
            }
        }
    }
}

// MARK: - Bar strip

/// A row of rounded bars, for a value per day or week. Empty part is the track,
/// filled part ink, and the bar at `highlight` (usually the current period) is signal red.
public struct KBarStrip: View {
    let values: [Double]
    var highlight: Int?
    var spacing: CGFloat

    public init(_ values: [Double], highlight: Int? = nil, spacing: CGFloat = 4) {
        self.values = values
        self.highlight = highlight
        self.spacing = spacing
    }

    public var body: some View {
        let top = max(values.max() ?? 0, 1)
        GeometryReader { geo in
            let count = CGFloat(max(values.count, 1))
            let width = max((geo.size.width - spacing * (count - 1)) / count, 2)
            HStack(alignment: .bottom, spacing: spacing) {
                ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                    let fraction = min(max(value / top, 0), 1)
                    ZStack(alignment: .bottom) {
                        Capsule().fill(Color.kTrack)
                        if value > 0 {
                            Capsule()
                                .fill(index == highlight ? Color.kSignal : Color.kInk)
                                .frame(height: max(geo.size.height * fraction, width))
                        }
                    }
                    .frame(width: width)
                }
            }
        }
        .accessibilityElement()
        .accessibilityValue(Text(verbatim: values.map { Num0.text($0) }.joined(separator: ", ")))
    }
}

enum Num0 {
    static func text(_ v: Double) -> String {
        v.rounded() == v ? String(Int(v)) : String(format: "%.1f", v)
    }
}

// MARK: - Legend row

/// A coloured dot, a label and a value on the right. Under rings and charts.
public struct KLegendRow: View {
    let color: Color
    let title: Text
    let value: String

    public init(color: Color, title: LocalizedStringKey, value: String) {
        self.color = color
        self.title = Text(title)
        self.value = value
    }

    public var body: some View {
        HStack(spacing: Kjerne.Space.s) {
            Circle().fill(color).frame(width: 10, height: 10)
            title
                .font(KFont.body)
                .foregroundStyle(Color.kInk)
            Spacer(minLength: Kjerne.Space.xs)
            Text(verbatim: value)
                .font(KFont.number)
                .foregroundStyle(Color.kInk)
        }
        .padding(.vertical, Kjerne.Space.xs)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Dotted divider

/// A divider made of dots, for separating a total from the lines above it.
public struct KDottedDivider: View {
    public init() {}

    public var body: some View {
        GeometryReader { geo in
            Path { p in
                p.move(to: CGPoint(x: 1, y: 1))
                p.addLine(to: CGPoint(x: geo.size.width - 1, y: 1))
            }
            .stroke(Color.kTertiaryInk, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [0.1, 7]))
        }
        .frame(height: 2)
        .accessibilityHidden(true)
    }
}

// MARK: - Stat rows

/// A stack of rows on white surfaces with thin gaps between them, rounded as one block.
/// Put `KStatRow`, `KCheckRow` or `KLinkRow` inside.
public struct KStatGroup<Content: View>: View {
    let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        VStack(spacing: 2) {
            content
        }
        .clipShape(RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous))
    }
}

/// Icon, title, value. The value is mono.
public struct KStatRow: View {
    let icon: String?
    let title: Text
    let value: String

    public init(icon: String? = nil, title: LocalizedStringKey, value: String) {
        self.icon = icon
        self.title = Text(title)
        self.value = value
    }

    public var body: some View {
        HStack(spacing: Kjerne.Space.s) {
            if let icon {
                Image(systemName: icon)
                    .font(.body)
                    .foregroundStyle(Color.kInk)
                    .frame(width: 24)
            }
            title
                .font(KFont.body)
                .foregroundStyle(Color.kInk)
                .lineLimit(1)
            Spacer(minLength: Kjerne.Space.xs)
            Text(verbatim: value)
                .font(KFont.number)
                .foregroundStyle(Color.kSecondaryInk)
                .lineLimit(1)
        }
        .padding(.horizontal, Kjerne.Space.m)
        .frame(maxWidth: .infinity, minHeight: 56)
        .background(Color.kSurface)
        .accessibilityElement(children: .combine)
    }
}

/// A row with a square checkbox on the right, for filters and multiple choice.
public struct KCheckRow: View {
    let title: Text
    let isOn: Bool
    let action: () -> Void

    public init(_ title: LocalizedStringKey, isOn: Bool, action: @escaping () -> Void) {
        self.title = Text(title)
        self.isOn = isOn
        self.action = action
    }

    public init(verbatim title: String, isOn: Bool, action: @escaping () -> Void) {
        self.title = Text(verbatim: title)
        self.isOn = isOn
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: Kjerne.Space.s) {
                title
                    .font(KFont.body)
                    .foregroundStyle(Color.kInk)
                Spacer(minLength: Kjerne.Space.xs)
                KCheckbox(isOn: isOn)
            }
            .padding(.horizontal, Kjerne.Space.m)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(Color.kSurface)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// A row that leads somewhere: title and a chevron.
public struct KLinkRow: View {
    let title: Text
    let action: () -> Void

    public init(_ title: LocalizedStringKey, action: @escaping () -> Void) {
        self.title = Text(title)
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack {
                title
                    .font(KFont.body)
                    .foregroundStyle(Color.kInk)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.kTertiaryInk)
            }
            .padding(.horizontal, Kjerne.Space.m)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(Color.kSurface)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// A square checkbox: ink with a white tick when on, an outline when off.
public struct KCheckbox: View {
    let isOn: Bool

    public init(isOn: Bool) {
        self.isOn = isOn
    }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(isOn ? Color.kInk : Color.clear)
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .strokeBorder(isOn ? Color.clear : Color.kTertiaryInk, lineWidth: Kjerne.Stroke.regular)
            if isOn {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.kInkInverse)
            }
        }
        .frame(width: 22, height: 22)
        .accessibilityHidden(true)
    }
}

// MARK: - Tile

/// A white card with a title, an optional subtitle and any content below.
/// Two tiles side by side make a dashboard row.
public struct KTile<Content: View>: View {
    let title: Text
    let subtitle: Text?
    let content: Content

    public init(_ title: LocalizedStringKey, subtitle: LocalizedStringKey? = nil, @ViewBuilder content: () -> Content) {
        self.title = Text(title)
        self.subtitle = subtitle.map { Text($0) }
        self.content = content()
    }

    public init(verbatim title: String, subtitle: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = Text(verbatim: title)
        self.subtitle = subtitle.map { Text(verbatim: $0) }
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.xxs) {
            title
                .font(KFont.headline.weight(.regular))
                .foregroundStyle(Color.kInk)
            if let subtitle {
                subtitle
                    .font(KFont.secondary)
                    .foregroundStyle(Color.kSecondaryInk)
            }
            content
                .padding(.top, Kjerne.Space.s)
        }
        .kCard(padding: Kjerne.Space.m + 4)
        .clipShape(RoundedRectangle(cornerRadius: Kjerne.Radius.large + 8, style: .continuous))
    }
}

// MARK: - Icon circle

/// An SF Symbol in a circle. Selected = signal red with a white symbol.
/// For a row of choices (sport, tool, mode) or a leading icon in a list.
public struct KIconCircle: View {
    let systemName: String
    var isSelected: Bool
    var size: CGFloat

    public init(_ systemName: String, isSelected: Bool = false, size: CGFloat = 44) {
        self.systemName = systemName
        self.isSelected = isSelected
        self.size = size
    }

    public var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.42))
            .foregroundStyle(isSelected ? Color.white : Color.kInk)
            .frame(width: size, height: size)
            .background(Circle().fill(isSelected ? Color.kSignal : Color.kFill))
            .accessibilityHidden(true)
    }
}
