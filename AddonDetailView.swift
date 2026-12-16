
import SwiftUI

struct AddonDetailView: View {
    let addon: Addon
    @ObservedObject var manager: AddonManager

    private var fileURL: URL {
        FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        )[0]
        .appendingPathComponent("Addons")
        .appendingPathComponent(addon.fileName)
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

                    Text(addon.name)
                        .font(.title.bold())

                    Text(addon.fileName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 12)
            }

            Section("ファイル情報") {
                LabeledContent("形式", value: addon.fileType.uppercased())
                LabeledContent("容量", value: fileSize)

                LabeledContent(
                    "追加日",
                    value: addon.dateAdded.formatted(
                        date: .numeric,
                        time: .omitted
                    )
                )
            }

            if addon.fileType == "blmod" {
                Section("BLMOD情報") {
                    LabeledContent(
                        "作者",
                        value: addon.packageAuthor ?? "不明"
                    )

                    LabeledContent(
                        "バージョン",
                        value: addon.packageVersion ?? "不明"
                    )

                    if let description = addon.packageDescription {
                        Text(description)
                    }
                }

                Section("内包ファイル") {
                    let urls = manager.payloadURLs(for: addon)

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
                        preview: SharePreview(addon.name)
                    ) {
                        Label(
                            "ファイルを共有",
                            systemImage: "square.and.arrow.up"
                        )
                    }
                }
            }
        }
        .navigationTitle("MOD詳細")
        .navigationBarTitleDisplayMode(.inline)
    }
}
