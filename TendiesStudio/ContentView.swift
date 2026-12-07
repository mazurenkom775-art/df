import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var library = WallpaperLibrary()
    @State private var selectedTab = 0
    @State private var search = ""
    @State private var showImporter = false
    @State private var selected: WallpaperItem?
    @State private var showInstallInfo = false

    private let purple = Color(red: 0.55, green: 0.25, blue: 0.95)

    var filtered: [WallpaperItem] {
        let source = selectedTab == 1 ? library.items.filter { library.favorites.contains($0.id) } : library.items
        return source.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) || $0.category.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        ZStack {
            Color(red: 0.055, green: 0.045, blue: 0.09).ignoresSafeArea()
            VStack(spacing: 0) {
                header
                if selectedTab < 2 {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(filtered) { item in wallpaperRow(item) }
                            if filtered.isEmpty {
                                ContentUnavailableView("Пока пусто", systemImage: "photo.on.rectangle.angled",
                                                       description: Text("Импортируй файл .tendies или изображение"))
                                    .foregroundStyle(.white.opacity(0.8))
                            }
                        }.padding()
                    }
                } else {
                    historyView
                }
                tabBar
            }
        }
        .preferredColorScheme(.dark)
        .fileImporter(isPresented: $showImporter,
                      allowedContentTypes: [.item, .image],
                      allowsMultipleSelection: true) { result in
            if case .success(let urls) = result { urls.forEach { library.importFile($0) } }
        }
        .sheet(item: $selected) { item in preview(item) }
        .alert("Установка обоев", isPresented: $showInstallInfo) {
            Button("Понятно", role: .cancel) {}
        } message: {
            Text("iOS не предоставляет сторонним приложениям открытый способ устанавливать .tendies в PosterBoard. Попытка сохранена в истории, но системные обои не изменены.")
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("TENDIES").font(.system(size: 12, weight: .bold, design: .rounded)).tracking(3).foregroundStyle(purple)
                    Text(["Каталог", "Избранное", "История"][min(selectedTab, 2)])
                        .font(.system(size: 29, weight: .bold, design: .rounded)).foregroundStyle(.white)
                }
                Spacer()
                Button { showImporter = true } label: {
                    Image(systemName: "plus").font(.title2.bold()).foregroundStyle(.white)
                        .frame(width: 46, height: 46).background(purple, in: RoundedRectangle(cornerRadius: 15))
                }
            }
            if selectedTab < 2 {
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(.white.opacity(0.55))
                    TextField("Поиск обоев и категорий", text: $search).foregroundStyle(.white)
                }.padding(13).background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
            }
        }.padding()
    }

    private func wallpaperRow(_ item: WallpaperItem) -> some View {
        Button { selected = item } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 13).fill(LinearGradient(colors: [purple, .black], startPoint: .topLeading, endPoint: .bottomTrailing))
                    Image(systemName: item.isTendies ? "sparkles" : "photo").font(.title2).foregroundStyle(.white)
                }.frame(width: 66, height: 76)
                VStack(alignment: .leading, spacing: 5) {
                    Text(item.name).font(.headline).foregroundStyle(.white)
                    Text(item.category).font(.caption).foregroundStyle(.white.opacity(0.55))
                    Text(item.isTendies ? "Файл .tendies" : "Изображение").font(.caption2).foregroundStyle(purple)
                }
                Spacer()
                Button { library.toggleFavorite(item) } label: {
                    Image(systemName: library.favorites.contains(item.id) ? "heart.fill" : "heart")
                        .foregroundStyle(purple).font(.title3)
                }.buttonStyle(.plain)
            }.padding(12).background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18))
        }.buttonStyle(.plain)
    }

    private var historyView: some View {
        List {
            ForEach(Array(library.history.enumerated()), id: \.offset) { _, entry in
                Text(entry).listRowBackground(Color.white.opacity(0.06))
            }
        }.scrollContentBackground(.hidden)
    }

    private var tabBar: some View {
        HStack {
            tab("square.grid.2x2.fill", "Каталог", 0)
            tab("heart.fill", "Избранное", 1)
            tab("clock.fill", "История", 2)
        }.padding(.top, 12).padding(.bottom, 8).background(.black.opacity(0.35))
    }

    private func tab(_ icon: String, _ title: String, _ index: Int) -> some View {
        Button { selectedTab = index } label: {
            VStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 18, weight: .semibold))
                Text(title).font(.caption2)
            }.foregroundStyle(selectedTab == index ? purple : .white.opacity(0.5))
                .frame(maxWidth: .infinity)
        }
    }

    private func preview(_ item: WallpaperItem) -> some View {
        ZStack {
            Color(red: 0.055, green: 0.045, blue: 0.09).ignoresSafeArea()
            VStack(spacing: 18) {
                RoundedRectangle(cornerRadius: 30)
                    .fill(LinearGradient(colors: [purple, .black, Color.purple.opacity(0.5)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay {
                        VStack(spacing: 10) {
                            Image(systemName: "sparkles").font(.system(size: 45))
                            Text(item.name).font(.title2.bold())
                            Text(item.isTendies ? "TENDIES WALLPAPER" : "PREVIEW").font(.caption).tracking(2)
                        }.foregroundStyle(.white)
                    }
                    .frame(height: 430).padding(.horizontal, 24)
                Button("Попробовать установить") {
                    library.recordInstall(item)
                    selected = nil
                    showInstallInfo = true
                }.font(.headline).foregroundStyle(.white).padding().frame(maxWidth: .infinity)
                    .background(purple, in: RoundedRectangle(cornerRadius: 16)).padding(.horizontal, 24)
                Text("Предпросмотр приложения. Реальная установка через PosterBoard не поддерживается напрямую.")
                    .font(.caption).foregroundStyle(.white.opacity(0.5)).multilineTextAlignment(.center).padding(.horizontal)
            }
        }
    }
}
