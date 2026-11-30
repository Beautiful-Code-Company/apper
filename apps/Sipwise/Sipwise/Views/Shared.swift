import SwiftUI

extension WineType {
    /// The colour of the wine in the glass. Only used inside the small glass symbol.
    var glassColor: Color {
        switch self {
        case .red: return Color(light: 0x7A1F2B, dark: 0xA33A48)
        case .white: return Color(light: 0xD9C77A, dark: 0xD9C77A)
        case .rose: return Color(light: 0xE7A1A6, dark: 0xE7A1A6)
        case .sparkling: return Color(light: 0xE9DFA8, dark: 0xE9DFA8)
        case .dessert: return Color(light: 0xB8792A, dark: 0xC98A3A)
        }
    }
}

/// A small wine glass with the wine's colour. Used instead of bottle photos.
struct WineGlyph: View {
    let type: WineType
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Kjerne.Radius.medium, style: .continuous)
                .fill(Color.kFill)
            GlassShape(fill: true)
                .fill(type.glassColor)
                .frame(width: size * 0.42, height: size * 0.66)
            GlassShape(fill: false)
                .stroke(Color.kInk, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                .frame(width: size * 0.42, height: size * 0.66)
        }
        .frame(width: size, height: size * 1.25)
        .accessibilityLabel(Text(verbatim: type.rawValue))
    }
}

private struct GlassShape: Shape {
    let fill: Bool
    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = r.width, h = r.height
        let bowlBottom = h * 0.5
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.midX, y: r.minY + bowlBottom), control: CGPoint(x: r.maxX, y: r.minY + bowlBottom))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.minY), control: CGPoint(x: r.minX, y: r.minY + bowlBottom))
        if !fill {
            p.move(to: CGPoint(x: r.midX, y: r.minY + bowlBottom))
            p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
            p.move(to: CGPoint(x: r.midX - w * 0.4, y: r.maxY))
            p.addLine(to: CGPoint(x: r.midX + w * 0.4, y: r.maxY))
        }
        return p
    }
}

/// Price level as four dots. No amounts anywhere in the app.
struct PriceDots: View {
    let level: PriceLevel
    var body: some View {
        HStack(spacing: 3) {
            ForEach(1...4, id: \.self) { i in
                Circle()
                    .fill(i <= level.rawValue ? Color.kInk : Color.kTertiaryInk.opacity(0.5))
                    .frame(width: 6, height: 6)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: "Price level: \(level.name)"))
    }
}

/// Match percentage, right side of a card.
struct MatchLabel: View {
    let value: Int
    var body: some View {
        VStack(alignment: .trailing, spacing: 0) {
            Text(verbatim: "\(value)%")
                .font(.title3.weight(.bold))
                .monospacedDigit()
            Text("match")
                .font(.caption2)
                .foregroundStyle(Color.kSecondaryInk)
        }
    }
}

/// A small outlined tag under a card's text.
struct SourceTag: View {
    let icon: String
    let text: String
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.caption2)
            Text(verbatim: text).font(.caption)
        }
        .foregroundStyle(Color.kSecondaryInk)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .overlay(RoundedRectangle(cornerRadius: Kjerne.Radius.small, style: .continuous)
            .strokeBorder(Color.kHairline, lineWidth: Kjerne.Stroke.hairline))
    }
}

/// A pill-shaped filter button.
struct Chip: View {
    let title: String
    var icon: String? = nil
    var isOn: Bool = false
    var showsChevron: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: { KHaptics.select(); action() }) {
            HStack(spacing: 5) {
                if let icon { Image(systemName: icon).font(.footnote) }
                Text(verbatim: title)
                    .font(.subheadline.weight(isOn ? .semibold : .regular))
                    .lineLimit(1)
                if showsChevron { Image(systemName: "chevron.down").font(.caption2.weight(.semibold)) }
            }
            .foregroundStyle(Color.kInk)
            .padding(.horizontal, 12)
            .frame(minHeight: 34)
            .background(Capsule().fill(Color.kSurface))
            .overlay(Capsule().strokeBorder(isOn ? Color.kInk : Color.kHairline,
                                            lineWidth: isOn ? Kjerne.Stroke.selected : Kjerne.Stroke.hairline))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Lays out chips in rows that wrap.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 360
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > width, x > 0 { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            x += s.width + spacing
            rowHeight = max(rowHeight, s.height)
        }
        return CGSize(width: width, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > bounds.maxX, x > bounds.minX { x = bounds.minX; y += rowHeight + spacing; rowHeight = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            rowHeight = max(rowHeight, s.height)
        }
    }
}

/// Taste bars: this wine (ink bar) against your taste (red line).
struct TasteBars: View {
    let taste: Taste
    let type: WineType
    let profile: Taste
    @State private var showTerms = false

    var body: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            ForEach(TasteKey.keys(for: type)) { key in
                HStack(spacing: Kjerne.Space.s) {
                    Text(verbatim: key.name)
                        .font(.subheadline)
                        .frame(width: 86, alignment: .leading)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.kFill)
                            Capsule().fill(Color.kInk)
                                .frame(width: geo.size.width * taste[key] / 5)
                            Rectangle().fill(Color.kSignal)
                                .frame(width: 2, height: 16)
                                .offset(x: max(0, geo.size.width * profile[key] / 5 - 1))
                        }
                        .frame(height: 8)
                        .frame(maxHeight: .infinity)
                    }
                    .frame(height: 16)
                }
                .accessibilityElement()
                .accessibilityLabel(Text(verbatim: "\(key.name): \(Int(taste[key])) of 5. Your taste: \(Int(profile[key].rounded())) of 5."))
            }
            HStack(spacing: Kjerne.Space.m) {
                HStack(spacing: 5) { Capsule().fill(Color.kInk).frame(width: 14, height: 6); Text("This wine") }
                HStack(spacing: 5) { Rectangle().fill(Color.kSignal).frame(width: 2, height: 12); Text("Your taste") }
                Spacer(minLength: 0)
                Button("What do these mean?") { showTerms = true }
                    .underline()
            }
            .font(.caption)
            .foregroundStyle(Color.kSecondaryInk)
        }
        .sheet(isPresented: $showTerms) { TermsView() }
    }
}

/// A taste slider with its plain-language explanation.
struct TasteSlider: View {
    let key: TasteKey
    @Binding var value: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: key == .tannin ? "Tannin (red)" : key.name)
                .font(.headline)
            Text(verbatim: key.plain + " " + key.example)
                .font(.footnote)
                .foregroundStyle(Color.kSecondaryInk)
                .fixedSize(horizontal: false, vertical: true)
            Slider(value: $value, in: 0...5, step: 1)
                .tint(Color.kInk)
            HStack {
                Text(verbatim: key.low)
                Spacer()
                Text(verbatim: key.high)
            }
            .font(.caption)
            .foregroundStyle(Color.kSecondaryInk)
        }
    }
}

/// "What the words mean" sheet.
struct TermsView: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                ForEach(TasteKey.allCases) { key in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: key.name).font(.headline)
                        Text(verbatim: key.plain)
                        Text(verbatim: key.example).font(.subheadline).foregroundStyle(Color.kSecondaryInk)
                    }
                    .padding(.vertical, 4)
                }
                Section {
                    Text("The red line on each scale shows your taste.")
                        .font(.footnote).foregroundStyle(Color.kSecondaryInk)
                }
            }
            .navigationTitle("What the words mean")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.bold() } }
        }
        .presentationDetents([.medium, .large])
    }
}
