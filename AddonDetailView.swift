import SwiftUI

struct AddonDetailView: View {
    let addon: Addon

    @ObservedObject var manager: AddonManager

    @Environment(\.dismiss) private var dismiss

    @State private var showingEditor = false
    @State private var showingDeleteConfirmation = false

    private let categories = [
        "未分類",
        "建築",
        "アイテム",
        "モブ",
        "ワールド",
        "ツール",
        "その他"
    ]

    private var currentAddon: Addon {
        manager.addons.first { $0.id == addon.id } ?? addon
    }

    private var fileURL: URL {
        FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        )[0]
        .appendingPathComponent("Addons")
        .appendingPathComponent(currentAddon.fileName)
    }

    private var fileSize: String {
        guard let attributes = try? FileManager.default.attributesOfItem(
            atPath: fileURL.path
        ),
        let size = attributes[.size] as? NSNumber else {
            return "取得できません"
        }

        let formatter = ByteCountFormatter()
        formatter.countStyle = .file

        return formatter.string(fromByteCount: size.int64Value)
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    Image(systemName: "shippingbox.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(.purple)

                    Text(currentAddon.name)
                        .font(.title.bold())

                    Text(currentAddon.fileName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 12)
            }

            Section("管理") {
                Toggle(
                    "有効（ランチャー内）",
                    isOn: Binding(
                        get: { currentAddon.isEnabled },
                        set: { newValue in
                            var updated = currentAddon
                            updated.isEnabled = newValue
                            manager.updateAddon(updated)
                        }
                    )
                )

                Picker(
                    "カテゴリー",
                    selection: Binding(
                        get: { currentAddon.category },
                        set: { newValue in
                            var updated = currentAddon
                            updated.category = newValue
                            manager.updateAddon(updated)
                        }
                    )
                ) {
                    ForEach(categories, id: \.self) { category in
                        Text(category).tag(category)
                    }
                }

                Text("有効・無効はランチャー内の管理状態です。Minecraft本体のアドオンを直接ON/OFFする機能ではありません。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("ファイル情報") {
                LabeledContent(
                    "形式",
                    value: currentAddon.fileType.uppercased()
                )

                LabeledContent("容量", value: fileSize)

                LabeledContent(
                    "追加日",
                    value: currentAddon.dateAdded.formatted(
                        date: .numeric,
                        time: .omitted
                    )
                )
            }

            if currentAddon.fileType.lowercased() == "blmod" {
                Section("BLMOD情報") {
                    LabeledContent(
                        "作者",
                        value: currentAddon.packageAuthor ?? "不明"
                    )

                    LabeledContent(
                        "バージョン",
                        value: currentAddon.packageVersion ?? "不明"
                    )

                    if let description = currentAddon.packageDescription,
                       !description.isEmpty {
                        Text(description)
                    }

                    Button {
                        showingEditor = true
                    } label: {
                        Label(
                            "BLMOD情報を編集",
                            systemImage: "pencil"
                        )
                    }
                }

                Section("内包ファイル") {
                    let urls = manager.payloadURLs(for: currentAddon)

                    if urls.isEmpty {
                        Text("ファイルがありません")
                            .foregroundStyle(.secondary)
                    }

                    ForEach(urls, id: \.self) { url in
                        ShareLink(item: url) {
                            Label(
                                url.lastPathComponent,
                                systemImage: "square.and.arrow.up"
                            )
                        }
                    }
                }
            } else {
                Section("ファイル操作") {
                    ShareLink(
                        item: fileURL,
                        preview: SharePreview(currentAddon.name)
                    ) {
                        Label(
                            "ファイルを共有",
                            systemImage: "square.and.arrow.up"
                        )
                    }
                }
            }

            Section {
                Button(role: .destructive) {
                    showingDeleteConfirmation = true
                } label: {
                    Label("このファイルを削除", systemImage: "trash")
                }
            }
        }
        .navigationTitle("MOD詳細")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingEditor) {
            BLModMetadataEditor(
                addon: currentAddon,
                manager: manager
            )
        }
        .confirmationDialog(
            "このファイルを削除しますか？",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("削除する", role: .destructive) {
                manager.deleteAddon(currentAddon)
                dismiss()
            }

            Button("キャンセル", role: .cancel) {}
        } message: {
            Text("登録情報とランチャー内の保存ファイルを削除します。")
        }
    }
}

// MARK: - BLMOD Metadata Editor

struct BLModMetadataEditor: View {
    let addon: Addon

    @ObservedObject var manager: AddonManager

    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var version: String
    @State private var author: String
    @State private var description: String

    @State private var errorMessage: String?
    @State private var isSaving = false

    init(addon: Addon, manager: AddonManager) {
        self.addon = addon
        self.manager = manager

        _name = State(initialValue: addon.name)
        _version = State(initialValue: addon.packageVersion ?? "")
        _author = State(initialValue: addon.packageAuthor ?? "")
        _description = State(initialValue: addon.packageDescription ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("基本情報") {
                    TextField("名前", text: $name)
                    TextField("バージョン", text: $version)
                    TextField("作者", text: $author)
                }

                Section("説明") {
                    TextEditor(text: $description)
                        .frame(minHeight: 120)
                }

                Section {
                    Text("内包ファイルのデータは変更せず、BLMODの情報だけを更新します。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("BLMOD編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        save()
                    }
                    .disabled(
                        name.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        ).isEmpty || isSaving
                    )
                }
            }
            .alert(
                "保存エラー",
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

    private func save() {
        isSaving = true

        do {
            try manager.updateBLModMetadata(
                for: addon,
                name: name,
                version: version,
                author: author,
                description: description
            )

            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }

        isSaving = false
    }
}
