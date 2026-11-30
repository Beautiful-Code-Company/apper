import SwiftUI

/// Ask in your own words: "something fresh for salmon, mid price".
struct AskView: View {
    @EnvironmentObject private var state: AppState
    @EnvironmentObject private var purchases: PurchaseManager
    @State private var text = ""
    @State private var answers: [AskAnswer] = []
    @State private var showPaywall = false
    @State private var openWine: Wine?
    @FocusState private var focused: Bool

    private let presets = ["Fresh white for salmon", "Red for pizza night, budget", "Bubbles for a party", "A gift, premium red"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: Kjerne.Space.m) {
                            if answers.isEmpty { intro }
                            ForEach(answers) { a in
                                answerView(a).id(a.id)
                            }
                        }
                        .padding(.horizontal, Kjerne.Space.m)
                        .padding(.bottom, Kjerne.Space.m)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: answers.count) { _, _ in
                        if let last = answers.last { withAnimation { proxy.scrollTo(last.id, anchor: .top) } }
                    }
                }
                inputBar
            }
            .background(Color.kBackground)
            .navigationTitle("Ask")
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(item: $openWine) { WineDetailView(wine: $0) }
        }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            Text("Tell Sipwise what you need: the food, the occasion, the price level.")
                .font(.subheadline)
                .foregroundStyle(Color.kSecondaryInk)
                .padding(.top, Kjerne.Space.xs)
            FlowLayout {
                ForEach(presets, id: \.self) { p in
                    Chip(title: p) { send(p) }
                }
            }
        }
    }

    private func answerView(_ a: AskAnswer) -> some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            HStack {
                Spacer(minLength: Kjerne.Space.xl)
                Text(verbatim: a.question)
                    .font(.subheadline)
                    .foregroundStyle(Color.kInkInverse)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.kInk))
            }
            HStack(alignment: .top, spacing: 6) {
                KSignalDot(size: 6).padding(.top, 6)
                Text(verbatim: a.text).font(.subheadline)
            }
            ForEach(a.picks) { pick in
                PickCard(pick: pick) {
                    if case .wine(let w, _) = pick { openWine = w }
                }
            }
        }
    }

    private var inputBar: some View {
        HStack(spacing: Kjerne.Space.xs) {
            TextField("Ask about wine…", text: $text, axis: .vertical)
                .lineLimit(1...4)
                .focused($focused)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Capsule().fill(Color.kSurface))
                .overlay(Capsule().strokeBorder(Color.kHairline, lineWidth: Kjerne.Stroke.hairline))
                .submitLabel(.send)
                .onSubmit { send(text) }
            Button { send(text) } label: {
                Image(systemName: "arrow.up")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.kInkInverse)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Color.kInk))
            }
            .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
            .accessibilityLabel(Text("Send"))
        }
        .padding(.horizontal, Kjerne.Space.m)
        .padding(.vertical, Kjerne.Space.xs)
        .background(Color.kBackground)
    }

    private func send(_ q: String) {
        let question = q.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty else { return }
        guard state.canAsk(isPro: purchases.isPro) else { showPaywall = true; return }
        state.countAsk()
        KHaptics.select()
        answers.append(AskEngine.answer(question, state: state))
        text = ""
        focused = false
    }
}
