
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var manager = AddonManager()

    var body: some View {
        TabView {
            HomeView(manager: manager)
                .tabItem {
                    Label("ホーム", systemImage: "house.fill")
                }

            AddonView(manager: manager)
                .tabItem {
                    Label("アドオン", systemImage: "cube.fill")
                }

            SettingsView()
                .tabItem {
                    Label("設定", systemImage: "gearshape.fill")
                }
        }
        .tint(.purple)
    }
}

struct HomeView: View {
    @ObservedObject var manager: AddonManager

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "cube.transparent.fill")
                    .font(.system(size: 70))
                    .foregroundStyle(.purple)

                Text("Bedrock Launcher")
                    .font(.largeTitle.bold())

                Text("Minecraft Add-on Manager")
                    .foregroundStyle(.secondary)

                Text("\(manager.addons.count) 個のアドオン")
                    .font(.headline)

                NavigationLink("アドオンを管理") {
                    AddonView(manager: manager)
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black)
            .navigationTitle("ホーム")
        }
    }
}

struct AddonView: View {
    @ObservedObject var manager: AddonManager
    @State private var showingImporter = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            List {
                if manager.addons.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "cube.box")
                            .font(.system(size: 36))
                            .foregroundStyle(.secondary)

                        Text("アドオンはありません")
                            .font(.headline)

                        Text("＋ボタンから追加できます")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                }

                ForEach(manager.addons) { addon in
                    HStack {
                        Image(systemName: "shippingbox.fill")
                            .foregroundStyle(.purple)

                        VStack(alignment: .leading) {
                            Text(addon.name)
                            Text(addon.fileType.uppercased())
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        ShareLink(
                            item: addonFileURL(addon),
                            preview: SharePreview(addon.name)
                        ) {
                            Image(systemName: "square.and.arrow.up")
                        }
                    }
                }
                .onDelete { offsets in
                    for index in offsets {
                        manager.deleteAddon(manager.addons[index])
                    }
                }
            }
            .navigationTitle("アドオン")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingImporter = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .fileImporter(
                isPresented: $showingImporter,
                allowedContentTypes: [
                    UTType(filenameExtension: "mcpack") ?? .data,
                    UTType(filenameExtension: "mcaddon") ?? .data,
                    UTType(filenameExtension: "mcworld") ?? .data
                ],
                allowsMultipleSelection: true
            ) { result in
                switch result {
                case .success(let urls):
                    for url in urls {
                        do {
                            try manager.importAddon(from: url)
                        } catch {
                            errorMessage = error.localizedDescription
                        }
                    }

                case .failure(let error):
                    errorMessage = error.localizedDescription
                }
            }
            .alert(
                "読み込みエラー",
                isPresented: Binding(
                    get: { errorMessage != nil },
                    set: { if !$0 { errorMessage = nil } }
                )
            ) {
                Button("OK") {
                    errorMessage = nil
                }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func addonFileURL(_ addon: Addon) -> URL {
        let documents = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        )[0]

        return documents
            .appendingPathComponent("Addons")
            .appendingPathComponent(addon.fileName)
    }
}

struct SettingsView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("アプリ") {
                    LabeledContent("名前", value: "Bedrock Launcher")
                    LabeledContent("バージョン", value: "0.1.0")
                }
            }
            .navigationTitle("設定")
        }
    }
}
