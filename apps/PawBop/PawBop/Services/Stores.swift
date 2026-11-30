import Foundation
import UIKit

enum Files {
    static var support: URL {
        let url = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static func folder(_ name: String) -> URL {
        let url = support.appendingPathComponent(name, isDirectory: true)
        if !FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = false
            var u = url
            try? u.setResourceValues(values)
        }
        return url
    }

    static var cache: URL {
        let url = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("PawBop", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}

// MARK: - My pets

/// The user's own pets, kept only on this iPhone.
@MainActor
final class MyPetsStore: ObservableObject {
    @Published private(set) var pets: [Pet] = []
    private let indexURL = Files.folder("MyPets").appendingPathComponent("pets.json")

    init() {
        if let data = try? Data(contentsOf: indexURL),
           let saved = try? JSONDecoder().decode([Pet].self, from: data) {
            pets = saved
        }
    }

    func photoURL(for pet: Pet) -> URL? {
        pet.photoFile.map { Files.folder("MyPets").appendingPathComponent($0) }
    }

    func photo(for pet: Pet) -> UIImage? {
        photoURL(for: pet).flatMap { UIImage(contentsOfFile: $0.path) }
    }

    func photoData(for pet: Pet) -> Data? {
        photoURL(for: pet).flatMap { try? Data(contentsOf: $0) }
    }

    @discardableResult
    func add(name: String, species: Species, image: UIImage) -> Pet? {
        let prepared = image.preparedForUpload()
        guard let data = prepared.jpegData(compressionQuality: 0.85) else { return nil }
        let id = "my-" + UUID().uuidString.prefix(8).lowercased()
        let file = "\(id).jpg"
        do {
            try data.write(to: Files.folder("MyPets").appendingPathComponent(file), options: .completeFileProtection)
        } catch { return nil }
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let pet = Pet(id: id, name: clean.isEmpty ? (species == .cat ? "My cat" : "My dog") : String(clean.prefix(16)),
                      species: species, look: species == .cat ? "cat" : "dog",
                      tint: 0xCCCCCC, photoFile: file)
        pets.insert(pet, at: 0)
        save()
        return pet
    }

    func rename(_ pet: Pet, to name: String) {
        guard let i = pets.firstIndex(where: { $0.id == pet.id }) else { return }
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        pets[i].name = String(clean.prefix(16))
        save()
    }

    func delete(_ pet: Pet) {
        if let url = photoURL(for: pet) { try? FileManager.default.removeItem(at: url) }
        pets.removeAll { $0.id == pet.id }
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(pets) { try? data.write(to: indexURL, options: .atomic) }
    }
}

// MARK: - History

struct Creation: Identifiable, Codable, Hashable {
    let id: String
    let date: Date
    var recipe: Recipe
    var edits: EditSettings
    /// Silent clip from the AI.
    var clipFile: String
    /// Finished video with song and edits.
    var videoFile: String

    var title: String { recipe.moment?.title ?? recipe.move.title }
}

/// Everything the user has made, kept only on this iPhone.
@MainActor
final class HistoryStore: ObservableObject {
    @Published private(set) var items: [Creation] = []
    private let folder = Files.folder("History")
    private var indexURL: URL { folder.appendingPathComponent("history.json") }

    init() {
        if let data = try? Data(contentsOf: indexURL),
           let saved = try? JSONDecoder().decode([Creation].self, from: data) {
            items = saved.filter { FileManager.default.fileExists(atPath: url(for: $0.videoFile).path) }
        }
    }

    func url(for file: String) -> URL { folder.appendingPathComponent(file) }

    /// Moves the new clip into History and makes the first finished video.
    func add(recipe: Recipe, clip: URL) async throws -> Creation {
        let id = UUID().uuidString.lowercased()
        let clipFile = "\(id)-clip.mp4"
        try FileManager.default.moveItem(at: clip, to: url(for: clipFile))
        var edits = EditSettings(songID: recipe.songID, format: recipe.format)
        edits.watermark = UserDefaults.standard.object(forKey: "watermark") as? Bool ?? true
        let creation = Creation(id: id, date: Date(), recipe: recipe, edits: edits,
                                clipFile: clipFile, videoFile: "\(id)-v1.mp4")
        try await VideoComposer.export(clip: url(for: clipFile), edits: edits, sign: recipe.signText,
                                       to: url(for: creation.videoFile))
        items.insert(creation, at: 0)
        save()
        return creation
    }

    /// Applies new edits and writes a new finished video.
    func update(_ creation: Creation, edits: EditSettings) async throws -> Creation {
        var updated = creation
        updated.edits = edits
        let version = (Int(creation.videoFile.split(separator: "-v").last?.dropLast(4) ?? "1") ?? 1) + 1
        updated.videoFile = "\(creation.id)-v\(version).mp4"
        try await VideoComposer.export(clip: url(for: creation.clipFile), edits: edits,
                                       sign: creation.recipe.signText, to: url(for: updated.videoFile))
        try? FileManager.default.removeItem(at: url(for: creation.videoFile))
        if let i = items.firstIndex(where: { $0.id == creation.id }) { items[i] = updated }
        save()
        return updated
    }

    func delete(_ creation: Creation) {
        try? FileManager.default.removeItem(at: url(for: creation.clipFile))
        try? FileManager.default.removeItem(at: url(for: creation.videoFile))
        items.removeAll { $0.id == creation.id }
        save()
    }

    func creation(id: String) -> Creation? { items.first { $0.id == id } }

    private func save() {
        if let data = try? JSONEncoder().encode(items) { try? data.write(to: indexURL, options: .atomic) }
    }
}
