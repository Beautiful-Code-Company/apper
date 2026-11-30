import SwiftUI

/// Pieces shared by the Privacy tab and the Clean & Share extension.

extension Finding.Kind {
    var title: LocalizedStringKey {
        switch self {
        case .face: "Faces"
        case .text: "Text and plates"
        case .code: "QR and barcodes"
        }
    }

    var icon: String {
        switch self {
        case .face: "face.dashed"
        case .text: "textformat"
        case .code: "qrcode"
        }
    }
}

/// The photo with Smart Blur applied, and an outline around each area. Tap an area to switch it.
struct PreviewWithAreas: View {
    let item: CleanItem
    let blurred: CGImage?
    @ObservedObject var model: CleanModel

    var body: some View {
        if let image = blurred ?? item.preview {
            Image(decorative: image, scale: 1)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .overlay {
                    GeometryReader { geo in
                        ForEach(item.findings) { finding in
                            let r = finding.rect
                            let on = model.isBlurred(finding)
                            let shape = RoundedRectangle(cornerRadius: finding.kind == .face ? 999 : 4, style: .continuous)
                            shape
                                .strokeBorder(on ? Color.white.opacity(0.9) : Color.kSignal,
                                              style: StrokeStyle(lineWidth: 1.5, dash: on ? [] : [4, 3]))
                                .contentShape(shape)
                                .frame(width: max(24, r.width * geo.size.width), height: max(24, r.height * geo.size.height))
                                .position(x: r.midX * geo.size.width, y: r.midY * geo.size.height)
                                .onTapGesture {
                                    model.toggle(finding)
                                    KHaptics.select()
                                }
                                .accessibilityLabel(Text(finding.kind.title))
                                .accessibilityValue(on ? Text("Blurred") : Text("Visible"))
                                .accessibilityAddTraits(.isButton)
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous))
                .frame(maxWidth: .infinity)
                .frame(maxHeight: 420)
        }
    }
}

/// Location, date, phone and software in one photo, each marked as removed.
struct FileInfoRows: View {
    let metadata: PhotoMetadata

    var body: some View {
        if metadata.isEmpty {
            Text("Nothing hidden found.")
                .font(KFont.secondary)
                .foregroundStyle(Color.kSecondaryInk)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, Kjerne.Space.xs)
        } else {
            VStack(spacing: 0) {
                let rows = lines
                ForEach(Array(rows.enumerated()), id: \.offset) { index, line in
                    if index > 0 { KHairline() }
                    row(line)
                }
            }
        }
    }

    private struct Line {
        let icon: String
        let title: LocalizedStringKey
        let value: String?
        let highlight: Bool
    }

    private var lines: [Line] {
        var result: [Line] = []
        if let location = metadata.locationText {
            result.append(Line(icon: "location", title: "Location", value: location, highlight: true))
        }
        if let date = metadata.dateTaken {
            result.append(Line(icon: "clock", title: "Taken", value: date, highlight: false))
        }
        if let camera = metadata.camera {
            result.append(Line(icon: "iphone", title: "Phone", value: camera, highlight: false))
        }
        if let software = metadata.software {
            result.append(Line(icon: "app", title: "Software", value: software, highlight: false))
        }
        if metadata.otherCount > 0 {
            result.append(Line(icon: "slider.horizontal.3", title: "Camera settings", value: nil, highlight: false))
        }
        return result
    }

    private func row(_ line: Line) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Kjerne.Space.s) {
            Image(systemName: line.icon)
                .foregroundStyle(line.highlight ? Color.kSignal : Color.kInk)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(line.title).font(KFont.body).foregroundStyle(Color.kInk)
                if let value = line.value {
                    Text(verbatim: value)
                        .font(KFont.secondary)
                        .foregroundStyle(Color.kSecondaryInk)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            Spacer(minLength: Kjerne.Space.xs)
            RemovedTag()
        }
        .padding(.vertical, Kjerne.Space.xs)
        .accessibilityElement(children: .combine)
    }
}

/// Small "Removed" tag at the end of a row.
struct RemovedTag: View {
    var body: some View {
        KBadge("Removed")
    }
}


/// One Smart Blur kind with its count and an on/off switch.
struct KindToggleRow: View {
    let kind: Finding.Kind
    @ObservedObject var model: CleanModel

    var body: some View {
        Toggle(isOn: Binding(
            get: { model.blurredKinds.contains(kind) },
            set: { model.setKind(kind, on: $0); KHaptics.select() }
        )) {
            HStack(spacing: Kjerne.Space.s) {
                Image(systemName: kind.icon)
                    .foregroundStyle(Color.kInk)
                    .frame(width: 24)
                Text(kind.title)
                    .font(KFont.body)
                    .foregroundStyle(Color.kInk)
                Text(verbatim: "\(model.count(of: kind))")
                    .font(KFont.secondary)
                    .foregroundStyle(Color.kSecondaryInk)
            }
        }
        .kToggleTint()
        .padding(.vertical, Kjerne.Space.xs)
    }
}
