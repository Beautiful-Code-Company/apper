import SwiftUI

/// Full-screen flow after "Make video": generating, then the result.
struct StudioView: View {
    @EnvironmentObject private var studio: Studio
    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                switch studio.state {
                case .idle:
                    Color.clear.onAppear { dismiss() }
                case .making(let progress):
                    GeneratingView(recipe: studio.recipe, progress: progress)
                case .done(let id):
                    if let creation = history.creation(id: id) {
                        ResultView(creationID: creation.id, isNew: true)
                    } else {
                        Color.clear
                    }
                case .failed(let message):
                    FailedView(message: message) {
                        studio.reset()
                        dismiss()
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        studio.reset()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("Close")
                }
            }
        }
    }
}

struct GeneratingView: View {
    let recipe: Recipe?
    let progress: Double
    @State private var bounce = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: Kjerne.Space.l) {
            Spacer()
            HStack(spacing: -12) {
                ForEach(Array((recipe?.crew ?? []).enumerated()), id: \.element.id) { index, pet in
                    PetAvatar(pet: pet, size: 88)
                        .overlay(Circle().strokeBorder(Color.kBackground, lineWidth: 3))
                        .offset(y: bounce ? -14 : 0)
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.4).repeatForever().delay(Double(index) * 0.15), value: bounce)
                }
            }
            VStack(spacing: Kjerne.Space.xs) {
                Text("Making your video").font(KFont.title)
                Text("Your crew is learning the moves. This takes about a minute. You can close this screen; we'll let you know when it's ready.")
                    .font(KFont.secondary)
                    .foregroundStyle(Color.kSecondaryInk)
                    .multilineTextAlignment(.center)
            }
            ProgressView(value: progress)
                .tint(Color.kSignal)
                .padding(.horizontal, Kjerne.Space.xl)
            Text(verbatim: "\(Int(progress * 100)) %")
                .font(KFont.footnote.monospacedDigit())
                .foregroundStyle(Color.kSecondaryInk)
            Spacer()
            Spacer()
        }
        .padding(Kjerne.Space.l)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .kScreenBackground()
        .onAppear { bounce = true }
    }
}

struct FailedView: View {
    let message: String
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: Kjerne.Space.m) {
            Spacer()
            Image(systemName: "exclamationmark.circle").font(.system(size: 44))
            Text(verbatim: message)
                .font(KFont.body)
                .multilineTextAlignment(.center)
            Spacer()
            Button("OK", action: onClose).buttonStyle(.kPrimary)
        }
        .padding(Kjerne.Space.l)
        .kScreenBackground()
    }
}
