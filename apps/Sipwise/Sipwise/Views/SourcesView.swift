import SwiftUI

/// Every wine data source we know of. The ones we may use can be switched on.
struct SourcesView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Kjerne.Space.l) {
                    VStack(alignment: .leading, spacing: Kjerne.Space.xs) {
                        KSectionLabel(verbatim: "Available now")
                        SourceToggles()
                        Text("Discover mixes every source you turn on. Each card shows where it comes from.")
                            .font(.footnote)
                            .foregroundStyle(Color.kSecondaryInk)
                            .padding(.horizontal, 4)
                    }
                    group("Coming in version 2", .version2)
                    group("Needs a paid licence", .paid)
                    group("Not possible today", .unavailable)
                }
                .padding(Kjerne.Space.m)
            }
            .background(Color.kBackground)
            .navigationTitle("Wine data")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.bold() }
            }
        }
    }

    private func group(_ title: String, _ status: DataSource.Status) -> some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.xs) {
            KSectionLabel(verbatim: title)
            VStack(spacing: 0) {
                let list = DataSource.all.filter { $0.status == status }
                ForEach(Array(list.enumerated()), id: \.element.id) { i, s in
                    if i > 0 { Divider() }
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: s.name).foregroundStyle(Color.kSecondaryInk)
                            Text(verbatim: s.detail).font(.footnote).foregroundStyle(Color.kTertiaryInk)
                        }
                        Spacer(minLength: Kjerne.Space.s)
                        KBadge(verbatim: s.badge)
                    }
                    .padding(.vertical, 10)
                }
            }
            .padding(.horizontal, Kjerne.Space.m)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.kSurface))
        }
    }
}
