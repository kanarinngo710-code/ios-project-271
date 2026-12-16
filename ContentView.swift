import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var manager = AddonManager()

    var body: some View {
        TabView {
            LauncherHome(manager: manager)
                .tabItem {
                    Label("ホーム", systemImage: "house.fill")
                }

            AddonLibrary(manager: manager)
                .tabItem {
                    Label("MOD", systemImage: "cube.transparent")
                }

            LoaderScreen()
                .tabItem {
                    Label("Loader", systemImage: "shippingbox.fill")
                }

            GameScreen(manager: manager)
                .tabItem {
                    Label("ゲーム", systemImage: "gamecontroller.fill")
                }

            SettingsScreen()
                .tabItem {
                    Label("設定", systemImage: "gearshape.fill")
                }
        }
        .tint(.purple)
    }
}

// MARK: - Home

struct LauncherHome: View {
    @ObservedObject var manager: AddonManager

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("BEDROCKMC")
                            .font(.caption.bold())
                            .tracking(3)
                            .foregroundStyle(.purple)

                        Text("Launcher")
                            .font(.system(size: 34, weight: .bold))

                        Text("Your Bedrock game platform")
                            .foregroundStyle(.secondary)
                    }

                    ZStack {
                        RoundedRectangle(cornerRadius: 24)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.purple.opacity(0.8),
                                        Color.blue.opacity(0.65),
                                        Color.black
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )

                        VStack(alignment: .leading, spacing: 12) {
                            Image(systemName: "cube.transparent.fill")
                                .font(.system(size: 48))

                            Text("BEDROCKMC")
                                .font(.title.bold())

                            Text("Launcher Dashboard")
                                .foregroundStyle(.white.opacity(0.8))

                            Text("Version 0.4.0")
                                .font(.caption)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(.white.opacity(0.15))
                                .clipShape(Capsule())
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(24)
                    }
                    .frame(height: 190)

                    HStack(spacing: 12) {
                        StatCard(
                            title: "MOD FILES",
                            value: "\(manager.addons.count)",
                            icon: "cube.box.fill"
                        )

                        StatCard(
                            title: "LOADER",
                            value: "準備中",
                            icon: "shippingbox.fill"
                        )
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Launcher")
                            .font(.title2.bold())

                        NavigationLink {
                            AddonLibrary(manager: manager)
                        } label: {
                            ActionRow(
                                icon: "cube.transparent",
                                title: "MOD Library",
                                subtitle: "MODファイルを管理する"
                            )
                        }

                        NavigationLink {
                            LoaderScreen()
                        } label: {
                            ActionRow(
                                icon: "shippingbox",
                                title: "MOD Loader",
                                subtitle: "ローダーの状態を確認する"
                            )
                        }

                        NavigationLink {
                            GameScreen(manager: manager)
                        } label: {
                            ActionRow(
                                icon: "gamecontroller",
                                title: "Game Environment",
                                subtitle: "ゲーム連携を管理する"
                            )
                        }
                    }
                }
                .padding()
            }
            .background(Color(.systemBackground))
            .navigationBarHidden(true)
        }
    }
}

// MARK: - MOD Library

struct AddonLibrary: View {
    @ObservedObject var manager: AddonManager

    @State private var showingImporter = false
    @State private var searchText = ""
    @State private var errorMessage: String?

    @State private var selectedCategory = "すべて"
    @State private var sortOption = "追加日"

    private let categories = [
        "すべて",
        "未分類",
        "建築",
        "アイテム",
        "モブ",
        "ワールド",
        "ツール",
        "その他"
    ]

    private let sortOptions = [
        "追加日",
        "名前",
        "ファイル形式"
    ]

    private var filteredAddons: [Addon] {
        var result = manager.addons

        if !searchText.isEmpty {
            result = result.filter {
                $0.name.localizedCaseInsensitiveContains(searchText)
                || $0.fileName.localizedCaseInsensitiveContains(searchText)
            }
        }

        if selectedCategory != "すべて" {
            result = result.filter {
                $0.category == selectedCategory
            }
        }

        switch sortOption {
        case "名前":
            result.sort {
                $0.name.localizedCaseInsensitiveCompare($1.name)
                    == .orderedAscending
            }

        case "ファイル形式":
            result.sort {
                $0.fileType.localizedCaseInsensitiveCompare($1.fileType)
                    == .orderedAscending
            }

        default:
            result.sort {
                $0.dateAdded > $1.dateAdded
            }
        }

        return result
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Image(systemName: "cube.transparent.fill")
                            .font(.largeTitle)
                            .foregroundStyle(.purple)

                        VStack(alignment: .leading) {
                            Text("MOD Library")
                                .font(.title2.bold())

                            Text("\(manager.addons.count) files")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 8)
                }

                Section("表示設定") {
                    Picker("カテゴリー", selection: $selectedCategory) {
                        ForEach(categories, id: \.self) { category in
                            Text(category).tag(category)
                        }
                    }

                    Picker("並び替え", selection: $sortOption) {
                        ForEach(sortOptions, id: \.self) { option in
                            Text(option).tag(option)
                        }
                    }
                }

                Section("登録済みファイル") {
                    if filteredAddons.isEmpty {
                        ContentPlaceholder(
                            icon: "cube.box",
                            title: "MODがありません",
                            message: "検索条件を変更するか、＋ボタンから追加できます"
                        )
                    }

                    ForEach(filteredAddons) { addon in
                        NavigationLink {
                            AddonDetailView(
                                addon: addon,
                                manager: manager
                            )
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Image(systemName: "shippingbox.fill")
                                        .foregroundStyle(.purple)

                                    Text(addon.name)
                                        .font(.headline)

                                    Spacer()

                                    if !addon.isEnabled {
                                        Text("無効")
                                            .font(.caption2.bold())
                                            .foregroundStyle(.secondary)
                                    }

                                    Text(addon.fileType.uppercased())
                                        .font(.caption2.bold())
                                        .foregroundStyle(.secondary)
                                }

                                HStack(spacing: 8) {
                                    Text(addon.category)
                                    Text("・")
                                    Text(addon.fileType.uppercased())
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)

                                if addon.fileType == "blmod" {
                                    Text(
                                        "Version: \(addon.packageVersion ?? "不明")"
                                    )
                                    .font(.caption)

                                    if let author = addon.packageAuthor {
                                        Text("Author: \(author)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }

                                Text(
                                    "追加日: \(addon.dateAdded.formatted(date: .numeric, time: .omitted))"
                                )
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 5)
                            .contentShape(Rectangle())
                        }
                    }
                    .onDelete { offsets in
                        let selected = offsets.map {
                            filteredAddons[$0]
                        }

                        for addon in selected {
                            manager.deleteAddon(addon)
                        }
                    }
                }
            }
            .navigationTitle("MOD Library")
            .searchable(
                text: $searchText,
                prompt: "ファイルを検索"
            )
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        BLModCreatorView(manager: manager)
                    } label: {
                        Image(systemName: "shippingbox.and.arrow.down")
                    }
                }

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
                    UTType(filenameExtension: "mcworld") ?? .data,
                    UTType(filenameExtension: "blmod") ?? .data,
                    .zip,
                    .json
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
}

// MARK: - Loader

struct LoaderScreen: View {
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Image(systemName: "shippingbox.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(.purple)

                        Text("MOD Loader")
                            .font(.largeTitle.bold())

                        Text("BedrockMC Loader")
                            .foregroundStyle(.secondary)

                        Text("開発中")
                            .font(.caption.bold())
                            .foregroundStyle(.orange)
                    }
                    .padding(.vertical, 15)
                }

                Section("Loader Components") {
                    LoaderRow(
                        name: "MOD Parser",
                        detail: "MODファイル解析",
                        status: "実装中"
                    )

                    LoaderRow(
                        name: "Dependency Manager",
                        detail: "依存関係の管理",
                        status: "未実装"
                    )

                    LoaderRow(
                        name: "MOD Runtime",
                        detail: "MOD実行環境",
                        status: "未実装"
                    )

                    LoaderRow(
                        name: "Game Integration",
                        detail: "ゲームとの連携",
                        status: "研究中"
                    )
                }

                Section {
                    Text("iOS版Minecraftで独自MODを実行するには、ゲーム側の実行環境との連携方法を別途開発する必要があります。現在はまだ実行できません。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("MOD Loader")
        }
    }
}

// MARK: - Game

struct GameScreen: View {
    @ObservedObject var manager: AddonManager

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 14) {
                        Image(systemName: "gamecontroller.fill")
                            .font(.system(size: 55))
                            .foregroundStyle(.purple)

                        Text("Game Environment")
                            .font(.title.bold())

                        Text("Minecraft Bedrock Edition")
                            .foregroundStyle(.secondary)

                        Text("iOS")
                            .font(.caption.bold())
                            .padding(.horizontal, 15)
                            .padding(.vertical, 6)
                            .background(.purple.opacity(0.15))
                            .clipShape(Capsule())
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                }

                Section("Game Information") {
                    LabeledContent("Platform", value: "iPhone / iOS")
                    LabeledContent("Edition", value: "Bedrock")
                    LabeledContent("MOD files", value: "\(manager.addons.count)")
                    LabeledContent("Direct launch", value: "未対応")
                }

                Section("連携") {
                    Text("Minecraft本体をこのアプリ内にコピーして実行することはできません。対応ファイルを共有メニューからMinecraftへ渡す方式を利用します。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Game")
        }
    }
}

// MARK: - Settings

struct SettingsScreen: View {
    var body: some View {
        NavigationStack {
            List {
                Section("BedrockMC Launcher") {
                    LabeledContent("Version", value: "0.4.0")
                    LabeledContent("Platform", value: "iOS")
                    LabeledContent("Project", value: "BedrockMC")
                }

                Section("Development") {
                    LabeledContent("MOD Loader", value: "開発中")
                    LabeledContent("Game Runtime", value: "研究中")
                }
            }
            .navigationTitle("Settings")
        }
    }
}

// MARK: - Components

struct StatCard: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.purple)

            Text(value)
                .font(.title.bold())

            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct ActionRow: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.purple)
                .frame(width: 42, height: 42)
                .background(.purple.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .foregroundStyle(.tertiary)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }
}

struct LoaderRow: View {
    let name: String
    let detail: String
    let status: String

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(name)
                    .font(.headline)

                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(status)
                .font(.caption.bold())
                .foregroundStyle(.orange)
        }
        .padding(.vertical, 4)
    }
}

struct ContentPlaceholder: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 35))
                .foregroundStyle(.secondary)

            Text(title)
                .font(.headline)

            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 25)
    }
}
