import PhotosUI
import SwiftUI

struct MakeView: View {
    @EnvironmentObject private var maker: MakerModel
    @EnvironmentObject private var credits: CreditStore
    @EnvironmentObject private var studio: Studio
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var myPets: MyPetsStore
    @StateObject private var preview = SongPreview()
    @AppStorage("aiConsent") private var aiConsent = false

    @State private var showSettings = false
    @State private var showPaywall = false
    @State private var showConsent = false
    @State private var showStudio = false
    @State private var notice: String?
    @State private var makeAfterConsent = false

    private var recipe: Recipe { maker.recipe }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Kjerne.Space.l) {
                    CrewPicker(recipe: $maker.recipe, notice: $notice)
                    momentSection
                    if recipe.moment == nil {
                        moveSection
                        lookSection
                        sceneSection
                    }
                    songSection
                    formatSection
                    PromptCard(recipe: $maker.recipe)
                    makeButtons
                }
                .padding(.horizontal, Kjerne.Space.m)
                .padding(.vertical, Kjerne.Space.m)
            }
            .kScreenBackground()
            .navigationTitle("PawBop")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Settings")
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(isPresented: $showConsent, onDismiss: {
                if makeAfterConsent {
                    makeAfterConsent = false
                    make()
                }
            }) {
                ConsentSheet {
                    aiConsent = true
                    makeAfterConsent = true
                    showConsent = false
                }
            }
            .fullScreenCover(isPresented: $showStudio) { StudioView() }
            .alert(notice ?? "", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
                Button("OK", role: .cancel) { notice = nil }
            }
            .onDisappear { preview.stop() }
        }
    }

    // MARK: Sections

    private var momentSection: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            SectionTitle(title: "Pick a moment", detail: "Optional")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Kjerne.Space.xs) {
                    KChip(title: "Just dance", symbol: "music.note", isSelected: recipe.moment == nil) {
                        maker.recipe.apply(moment: nil)
                    }
                    ForEach(Moment.all) { moment in
                        KChip(title: moment.title, symbol: moment.symbol, isSelected: recipe.momentID == moment.id) {
                            maker.recipe.apply(moment: moment)
                        }
                    }
                }
            }
            .scrollClipDisabled()
        }
    }

    private var moveSection: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            SectionTitle(title: "Pick a move")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Kjerne.Space.xs) {
                    ForEach(Move.all) { move in
                        KChip(title: move.title, symbol: move.symbol, isSelected: recipe.moveID == move.id) {
                            maker.recipe.moveID = move.id
                        }
                    }
                }
            }
            .scrollClipDisabled()
        }
    }

    private var lookSection: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            SectionTitle(title: "Pick a look")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Kjerne.Space.xs) {
                    ForEach(Look.all) { look in
                        KChip(title: look.title, symbol: look.symbol, isSelected: recipe.lookID == look.id) {
                            maker.recipe.lookID = look.id
                        }
                    }
                }
            }
            .scrollClipDisabled()
        }
    }

    private var sceneSection: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            SectionTitle(title: "Pick a scene")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Kjerne.Space.xs) {
                    ForEach(DanceScene.all) { scene in
                        KChip(title: scene.title, isSelected: recipe.sceneID == scene.id) {
                            maker.recipe.sceneID = scene.id
                        }
                    }
                }
            }
            .scrollClipDisabled()
        }
    }

    private var songSection: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            SectionTitle(title: "Pick a song", detail: "Original songs")
            SongList(selection: $maker.recipe.songID, preview: preview)
        }
    }

    private var formatSection: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            SectionTitle(title: "Format")
            KSegmented(selection: $maker.recipe.format, options: VideoFormat.allCases) { format in
                Text(verbatim: format.title)
            }
        }
    }

    private var makeButtons: some View {
        VStack(spacing: Kjerne.Space.s) {
            Button(action: tapMake) {
                Label("Make video", systemImage: "wand.and.stars")
            }
            .buttonStyle(.kPrimary)
            .disabled(studio.isBusy)

            Text(verbatim: "Uses 1 video · \(credits.remainingText)")
                .font(KFont.footnote)
                .foregroundStyle(Color.kSecondaryInk)

            Button(action: surprise) {
                Label("Surprise me", systemImage: "dice")
            }
            .buttonStyle(.kSecondary)
        }
        .padding(.top, Kjerne.Space.xs)
    }

    // MARK: Actions

    private func tapMake() {
        preview.stop()
        if recipe.crew.isEmpty { notice = "Pick at least one pet."; return }
        if let missing = recipe.missingSlots.first {
            notice = "Fill in \"\(missing.placeholder)\" in your prompt first."
            return
        }
        if !credits.canMake { showPaywall = true; return }
        if !aiConsent { showConsent = true; return }
        make()
    }

    private func make() {
        studio.start(recipe: recipe, myPets: myPets, credits: credits, history: history)
        showStudio = true
    }

    private func surprise() {
        KHaptics.select()
        maker.recipe.apply(moment: nil)
        maker.recipe.moveID = Move.all.randomElement()!.id
        maker.recipe.sceneID = DanceScene.all.randomElement()!.id
        maker.recipe.lookID = Look.all.randomElement()!.id
        maker.recipe.songID = Song.all.randomElement()!.id
    }
}

// MARK: - Crew

struct CrewPicker: View {
    @Binding var recipe: Recipe
    @Binding var notice: String?
    @EnvironmentObject private var myPets: MyPetsStore

    @State private var photoItem: PhotosPickerItem?
    @State private var showPhotoPicker = false
    @State private var showCamera = false
    @State private var checking = false
    @State private var newPet: NewPet?

    struct NewPet: Identifiable {
        let id = UUID()
        let image: UIImage
        let species: Species
    }

    private let columns = [GridItem(.adaptive(minimum: 76), spacing: Kjerne.Space.s)]

    var body: some View {
        VStack(alignment: .leading, spacing: Kjerne.Space.s) {
            SectionTitle(title: "Pick your crew", detail: "\(recipe.crew.count) of \(Recipe.maxCrew)")
            LazyVGrid(columns: columns, alignment: .leading, spacing: Kjerne.Space.s) {
                addButton
                ForEach(myPets.pets + Pet.builtIn) { pet in
                    petCell(pet)
                }
            }
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $photoItem, matching: .images)
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    await check(image)
                }
                photoItem = nil
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { image in
                showCamera = false
                if let image { Task { await check(image) } }
            }
            .ignoresSafeArea()
        }
        .sheet(item: $newPet) { pending in
            NamePetSheet(image: pending.image, species: pending.species) { name in
                if let pet = myPets.add(name: name, species: pending.species, image: pending.image) {
                    if recipe.crew.count < Recipe.maxCrew { recipe.crew.append(pet) }
                }
                newPet = nil
            }
            .presentationDetents([.medium])
        }
    }

    private var addButton: some View {
        Menu {
            Button { showPhotoPicker = true } label: { Label("Choose photo", systemImage: "photo") }
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                Button { showCamera = true } label: { Label("Take photo", systemImage: "camera") }
            }
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    Circle().strokeBorder(Color.kHairline, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    if checking { ProgressView() } else { Image(systemName: "plus").font(.title3) }
                }
                .frame(width: 64, height: 64)
                Text("Your pet").font(KFont.footnote).lineLimit(1)
            }
            .foregroundStyle(Color.kInk)
            .frame(maxWidth: .infinity)
        }
    }

    private func petCell(_ pet: Pet) -> some View {
        let selected = recipe.crew.contains { $0.id == pet.id }
        return Button {
            toggle(pet)
        } label: {
            VStack(spacing: 6) {
                PetAvatar(pet: pet, size: 64)
                    .overlay(Circle().strokeBorder(selected ? Color.kInk : Color.clear, lineWidth: 2).padding(-4))
                    .overlay(alignment: .topTrailing) {
                        if selected { KSignalDot(size: 10).offset(x: 2, y: -2) }
                    }
                Text(verbatim: pet.name)
                    .font(KFont.footnote.weight(selected ? .semibold : .regular))
                    .lineLimit(1)
            }
            .foregroundStyle(Color.kInk)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func toggle(_ pet: Pet) {
        if let i = recipe.crew.firstIndex(where: { $0.id == pet.id }) {
            recipe.crew.remove(at: i)
            KHaptics.select()
        } else if recipe.crew.count >= Recipe.maxCrew {
            notice = "Up to 3 at a time."
        } else {
            recipe.crew.append(pet)
            KHaptics.select()
        }
    }

    private func check(_ image: UIImage) async {
        checking = true
        let result = await PetCheck.check(image)
        checking = false
        switch result {
        case .ok(let species):
            newPet = NewPet(image: image, species: species)
        case .noPet:
            notice = "We couldn't find a cat or dog in this photo. Try one where your pet is clearly visible."
        case .hasPeople:
            notice = "Please use a photo with only your pet in it, no people."
        }
    }
}

struct NamePetSheet: View {
    let image: UIImage
    let species: Species
    let onSave: (String) -> Void
    @State private var name = ""

    var body: some View {
        VStack(spacing: Kjerne.Space.l) {
            Image(uiImage: image)
                .resizable().scaledToFill()
                .frame(width: 120, height: 120)
                .clipShape(Circle())
            Text(species == .cat ? "Nice cat!" : "Good dog!").font(KFont.title)
            TextField("Name (optional)", text: $name)
                .textInputAutocapitalization(.words)
                .padding(Kjerne.Space.s)
                .background(RoundedRectangle(cornerRadius: Kjerne.Radius.medium, style: .continuous).fill(Color.kSurface))
            Button("Add to crew") { onSave(name) }
                .buttonStyle(.kPrimary)
        }
        .padding(Kjerne.Space.l)
        .kScreenBackground()
    }
}

// MARK: - Songs

struct SongList: View {
    @Binding var selection: String
    @ObservedObject var preview: SongPreview

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Song.all) { song in
                let selected = selection == song.id
                HStack(spacing: Kjerne.Space.s) {
                    Button {
                        preview.toggle(song)
                    } label: {
                        Image(systemName: preview.playingID == song.id ? "stop.fill" : "play.fill")
                            .font(.subheadline)
                            .frame(width: Kjerne.Size.tapTarget, height: Kjerne.Size.tapTarget)
                            .background(Circle().fill(Color.kFill))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(preview.playingID == song.id ? "Stop preview" : "Play preview")

                    Button {
                        KHaptics.select()
                        selection = song.id
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: song.title).font(KFont.body.weight(selected ? .semibold : .regular))
                                Text(verbatim: song.vibe).font(KFont.footnote).foregroundStyle(Color.kSecondaryInk)
                            }
                            Spacer()
                            if selected { KSignalDot() }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .foregroundStyle(Color.kInk)
                .padding(.vertical, 6)
                if song.id != Song.all.last?.id { KHairline().padding(.leading, 56) }
            }
        }
        .padding(.horizontal, Kjerne.Space.s)
        .padding(.vertical, Kjerne.Space.xxs)
        .background(RoundedRectangle(cornerRadius: Kjerne.Radius.large, style: .continuous).fill(Color.kSurface))
    }
}

// MARK: - Camera

struct CameraPicker: UIViewControllerRepresentable {
    let onFinish: (UIImage?) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onFinish: (UIImage?) -> Void
        init(onFinish: @escaping (UIImage?) -> Void) { self.onFinish = onFinish }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            onFinish(info[.originalImage] as? UIImage)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onFinish(nil)
        }
    }
}
