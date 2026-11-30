import SwiftUI

/// "Your prompt": the full prompt in plain words, with fill-in slots the user taps to type in.
struct PromptCard: View {
    @Binding var recipe: Recipe
    @State private var editingSlot: PromptSlot?
    @State private var draft = ""
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            HStack {
                Text("Your prompt").font(KFont.headline)
                Spacer()
                Button(copied ? "Copied" : "Copy prompt") {
                    UIPasteboard.general.string = recipe.promptText
                    copied = true
                    KHaptics.select()
                    Task {
                        try? await Task.sleep(nanoseconds: 1_500_000_000)
                        copied = false
                    }
                }
                .font(KFont.footnote)
                .buttonStyle(.kQuiet)
            }

            promptText
                .font(KFont.body)
                .foregroundStyle(Color.kInk)
                .fixedSize(horizontal: false, vertical: true)

            if let slots = recipe.moment?.slots, !slots.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Kjerne.Space.xs) {
                        ForEach(slots) { slot in
                            slotChip(slot)
                        }
                    }
                }
            }

            if recipe.moment?.usesTeamColors == true {
                TeamColorPicker(selection: $recipe.teamColors)
            }
        }
        .kCard()
        .alert(editingSlot?.placeholder.capitalizedFirst ?? "", isPresented: Binding(
            get: { editingSlot != nil }, set: { if !$0 { editingSlot = nil } }
        )) {
            TextField(editingSlot?.placeholder ?? "", text: $draft)
                .textInputAutocapitalization(.words)
            Button("Done") {
                if let slot = editingSlot {
                    recipe.slots[slot.id] = String(SlotFilter.clean(draft).prefix(Recipe.maxSlotLength))
                }
                editingSlot = nil
            }
            Button("Cancel", role: .cancel) { editingSlot = nil }
        } message: {
            Text("Up to \(Recipe.maxSlotLength) letters. Real team names are fine: we only use the colours, never logos.")
        }
    }

    private var promptText: Text {
        recipe.promptPieces.reduce(Text(verbatim: "")) { result, piece in
            switch piece {
            case .text(let t):
                return result + Text(verbatim: t)
            case .slot(let slot, let value):
                if let value {
                    return result + Text(verbatim: value).fontWeight(.semibold)
                }
                return result + Text(verbatim: "[\(slot.placeholder)]").fontWeight(.semibold).foregroundColor(.kSecondaryInk)
            }
        }
    }

    private func slotChip(_ slot: PromptSlot) -> some View {
        let value = recipe.value(for: slot.id)
        return Button {
            draft = value ?? ""
            editingSlot = slot
        } label: {
            HStack(spacing: 6) {
                Image(systemName: value == nil ? "plus" : "pencil").font(.footnote)
                Text(verbatim: value ?? slot.placeholder).font(KFont.secondary)
            }
            .foregroundStyle(value == nil ? Color.kSecondaryInk : Color.kInk)
            .padding(.horizontal, 12)
            .frame(minHeight: 36)
            .background(Capsule().fill(Color.kFill))
            .overlay(Capsule().strokeBorder(Color.kHairline, lineWidth: Kjerne.Stroke.hairline))
        }
        .buttonStyle(.plain)
    }
}

/// Two shirt colours for Game day.
struct TeamColorPicker: View {
    @Binding var selection: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.xs) {
            Text("Team colours").font(KFont.footnote).foregroundStyle(Color.kSecondaryInk)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Kjerne.Space.xs) {
                    ForEach(TeamColor.all) { color in
                        let index = selection.firstIndex(of: color.id)
                        Button {
                            KHaptics.select()
                            toggle(color.id)
                        } label: {
                            Circle()
                                .fill(Color(hex: color.hex))
                                .frame(width: 32, height: 32)
                                .overlay(Circle().strokeBorder(Color.kHairline, lineWidth: Kjerne.Stroke.regular))
                                .overlay {
                                    if let index {
                                        Text(verbatim: "\(index + 1)")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(color.hex < 0x909090 ? Color.white : Color.black)
                                    }
                                }
                                .padding(3)
                                .overlay(Circle().strokeBorder(index != nil ? Color.kInk : Color.clear, lineWidth: Kjerne.Stroke.selected))
                                .frame(minWidth: Kjerne.Size.tapTarget, minHeight: Kjerne.Size.tapTarget)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(verbatim: color.name))
                    }
                }
            }
        }
    }

    private func toggle(_ id: String) {
        if let i = selection.firstIndex(of: id) {
            if selection.count > 1 { selection.remove(at: i) }
        } else {
            if selection.count >= 2 { selection.removeFirst() }
            selection.append(id)
        }
    }
}

/// Light cleaning of slot text on the phone. The server checks it again.
enum SlotFilter {
    private static let blocked = ["fuck", "shit", "bitch", "nazi", "hitler", "porn", "sex", "kill", "nigg", "cunt", "rape"]

    static func clean(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .filter { $0.isLetter || $0.isNumber || $0 == " " || $0 == "-" || $0 == "'" || $0 == "!" || $0 == "." }
        let lower = trimmed.lowercased()
        return blocked.contains(where: { lower.contains($0) }) ? "" : trimmed
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
