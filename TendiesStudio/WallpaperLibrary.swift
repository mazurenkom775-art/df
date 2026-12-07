import Foundation
import SwiftUI

struct WallpaperItem: Identifiable, Codable {
    var id = UUID()
    var name: String
    var category: String
    var filename: String
    var isTendies: Bool
    var dateAdded: Date = .now
}

@MainActor
final class WallpaperLibrary: ObservableObject {
    @Published var items: [WallpaperItem] = []
    @Published var favorites: Set<UUID> = []
    @Published var history: [String] = []

    private var folder: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Wallpapers", isDirectory: true)
    }

    init() {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        load()
    }

    func importFile(_ url: URL) {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        do {
            let name = url.deletingPathExtension().lastPathComponent
            let ext = url.pathExtension.lowercased()
            let destination = folder.appendingPathComponent(UUID().uuidString + "." + ext)
            try FileManager.default.copyItem(at: url, to: destination)
            items.insert(WallpaperItem(name: name, category: ext == "tendies" ? "Tendies" : "Мои обои",
                                       filename: destination.lastPathComponent, isTendies: ext == "tendies"), at: 0)
            save()
        } catch { }
    }

    func fileURL(for item: WallpaperItem) -> URL { folder.appendingPathComponent(item.filename) }

    func toggleFavorite(_ item: WallpaperItem) {
        if favorites.contains(item.id) { favorites.remove(item.id) } else { favorites.insert(item.id) }
    }

    func recordInstall(_ item: WallpaperItem) {
        history.insert("\(item.name) — \(Date.now.formatted(date: .abbreviated, time: .shortened))", at: 0)
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: "wallpaperItems")
        }
        UserDefaults.standard.set(favorites.map(\.uuidString), forKey: "favorites")
        UserDefaults.standard.set(history, forKey: "history")
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: "wallpaperItems"),
           let decoded = try? JSONDecoder().decode([WallpaperItem].self, from: data) { items = decoded }
        favorites = Set((UserDefaults.standard.stringArray(forKey: "favorites") ?? []).compactMap(UUID.init))
        history = UserDefaults.standard.stringArray(forKey: "history") ?? []
    }
}
