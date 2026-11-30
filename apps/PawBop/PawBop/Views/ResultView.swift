import SwiftUI

struct ResultView: View {
    let creationID: String
    var isNew = false

    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var studio: Studio
    @EnvironmentObject private var credits: CreditStore
    @EnvironmentObject private var myPets: MyPetsStore
    @EnvironmentObject private var maker: MakerModel
    @Environment(\.dismiss) private var dismiss

    @State private var showEdit = false
    @State private var showShare = false
    @State private var showPaywall = false
    @State private var confirmDelete = false
    @State private var reported = false

    private var creation: Creation? { history.creation(id: creationID) }

    var body: some View {
        Group {
            if let creation {
                content(creation)
            } else {
                Color.clear.onAppear { dismiss() }
            }
        }
        .kScreenBackground()
        .navigationTitle(creation?.title ?? "")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(_ creation: Creation) -> some View {
        ScrollView {
            VStack(spacing: Kjerne.Space.m) {
                VideoFrame(url: history.url(for: creation.videoFile),
                           aspect: creation.edits.format.aspect, muted: false)
                    .frame(maxHeight: 520)

                Button { showShare = true } label: {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.kPrimary)

                HStack(spacing: Kjerne.Space.s) {
                    Button { showEdit = true } label: { Label("Edit", systemImage: "slider.horizontal.3") }
                        .buttonStyle(.kSecondary)
                    Button { makeAgain(creation) } label: { Label("Make again", systemImage: "arrow.clockwise") }
                        .buttonStyle(.kSecondary)
                }

                HStack(spacing: Kjerne.Space.l) {
                    Button(reported ? "Reported. Thank you." : "Report") { reported = true }
                        .buttonStyle(.kQuiet)
                        .disabled(reported)
                    Button("Delete", role: .destructive) { confirmDelete = true }
                        .buttonStyle(.kQuiet)
                }
                .font(KFont.footnote)

                Text(verbatim: creation.recipe.promptText)
                    .font(KFont.footnote)
                    .foregroundStyle(Color.kSecondaryInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .kCard()
            }
            .padding(Kjerne.Space.m)
        }
        .sheet(isPresented: $showEdit) { EditView(creation: creation) }
        .sheet(isPresented: $showShare) { ShareView(creation: creation) }
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .alert("Delete this video?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) {
                history.delete(creation)
                if isNew { studio.reset() }
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("It is removed from this iPhone.")
        }
    }

    private func makeAgain(_ creation: Creation) {
        guard credits.canMake else { showPaywall = true; return }
        if isNew {
            studio.reset()
            studio.start(recipe: creation.recipe, myPets: myPets, credits: credits, history: history)
        } else {
            maker.use(creation.recipe)
            dismiss()
        }
    }
}
