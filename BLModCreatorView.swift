
import SwiftUI
import UniformTypeIdentifiers

// MARK: - 独自ファイル形式

private extension UTType {
    static var blmcpack: UTType {
        UTType(filenameExtension: "mcpack", conformingTo: .data) ?? .data
    }

    static var blmcaddon: UTType {
        UTType(filenameExtension: "mcaddon", conformingTo: .data) ?? .data
    }

    static var blmcworld: UTType {
        UTType(filenameExtension: "mcworld", conformingTo: .data) ?? .data
    }
}

// MARK: - BLMOD Models

private struct BLModExportPackage: Encodable {
    let format: String
    let formatVersion: Int
    let id: String
    let name: String
    let version: String
    let author: String?
    let description: String?
    let payloads: [BLModExportPayload]
}

private struct BLModExportPayload: Encodable {
    let fileName: String
    let base64: String
}

// MARK: - Creator View

struct BLModCreatorView: View {
    @ObservedObject var manager: AddonManager

    @State private var name = ""
    @State private var version = "1.0.0"
    @State private var author = ""
    @State private var description = ""

    @State private var selectedFiles: [URL] = []
    @State private var showingImporter = false
    @State private var isLoading = false
    @State private var outputURL: URL?
    @State private var errorMessage: String?

    private let allowedExtensions: Set<String> = [
        "mcpack", "mcaddon", "mcworld"
    ]

    private let allowedContentTypes: [UTType] = [
        .blmcpack,
        .blmcaddon,
        .blmcworld
    ]

    var body: some View {
        Form {
            Section {
                TextField("MOD名", text: $name)
                TextField("バージョン", text: $version)
                TextField("作者", text: $author)
                TextField("説明", text: $description)
            } header: {
                Text("パッケージ情報")
            }

            Section {
                Button {
                    showingImporter = true
                } label: {
                    Label(
                        selectedFiles.isEmpty
                            ? "MODファイルを選択"
                            : "ファイルを追加",
                        systemImage: "plus.circle"
                    )
                }
                .disabled(isLoading)

                if selectedFiles.isEmpty {
                    Text("まだファイルが選択されていません")
                        .foregroundStyle(.secondary)
                }

                ForEach(selectedFiles, id: \.absoluteString) { url in
                    Label(url.lastPathComponent, systemImage: "doc")
                        .font(.caption)
                }

                if !selectedFiles.isEmpty {
                    Button("選択をクリア", role: .destructive) {
                        clearSelectedFiles()
                    }
                    .disabled(isLoading)
                }
            } header: {
                Text("収録するファイル")
            } footer: {
                Text("mcpack・mcaddon・mcworldに対応。1つずつ追加できます。")
            }

            Section {
                Button {
                    createPackage()
                } label: {
                    HStack {
                        if isLoading {
                            ProgressView()
                        } else {
                            Label("BLMODを作成", systemImage: "shippingbox.fill")
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .disabled(
                    isLoading ||
                    name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                    version.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                    selectedFiles.isEmpty
                )

                if let outputURL {
                    ShareLink(
                        item: outputURL,
                        preview: SharePreview(outputURL.lastPathComponent)
                    ) {
                        Label(
                            "完成したBLMODを共有",
                            systemImage: "square.and.arrow.up"
                        )
                        .frame(maxWidth: .infinity)
                    }

                    Text("作成完了！MOD Libraryにも登録されています。")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
            }
        }
        .navigationTitle("BLMOD Creator")
        .fileImporter(
            isPresented: $showingImporter,
            allowedContentTypes: allowedContentTypes,
            allowsMultipleSelection: false
        ) { result in
            handleImportResult(result)
        }
        .alert("エラー", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK") {
                errorMessage = nil
            }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: - Import Result

    private func handleImportResult(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let sourceURL = urls.first else {
                return
            }

            let hasAccess = sourceURL.startAccessingSecurityScopedResource()

            defer {
                if hasAccess {
                    sourceURL.stopAccessingSecurityScopedResource()
                }
            }

            do {
                let fileName = sourceURL.lastPathComponent
                let fileExtension = sourceURL.pathExtension.lowercased()

                guard allowedExtensions.contains(fileExtension) else {
                    throw CreatorError.unsupportedFile
                }

                let data = try Data(contentsOf: sourceURL)

                guard data.count <= 100 * 1024 * 1024 else {
                    throw CreatorError.tooLarge
                }

                let documents = FileManager.default.urls(
                    for: .documentDirectory,
                    in: .userDomainMask
                )[0]

                let importFolder = documents
                    .appendingPathComponent(
                        "CreatorImports",
                        isDirectory: true
                    )
                    .appendingPathComponent(
                        UUID().uuidString,
                        isDirectory: true
                    )

                try FileManager.default.createDirectory(
                    at: importFolder,
                    withIntermediateDirectories: true
                )

                let destinationURL = importFolder
                    .appendingPathComponent(fileName)

                try data.write(
                    to: destinationURL,
                    options: .atomic
                )

                selectedFiles.append(destinationURL)
                outputURL = nil
                errorMessage = nil

            } catch {
                errorMessage = error.localizedDescription
            }

        case .failure(let error):
            let nsError = error as NSError

            if nsError.code != NSUserCancelledError {
                errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - Clear

    private func clearSelectedFiles() {
        for url in selectedFiles {
            try? FileManager.default.removeItem(
                at: url.deletingLastPathComponent()
            )
        }

        selectedFiles.removeAll()
        outputURL = nil
    }

    // MARK: - Create BLMOD

    private func createPackage() {
        guard !isLoading else {
            return
        }

        isLoading = true
        outputURL = nil

        defer {
            isLoading = false
        }

        do {
            guard !selectedFiles.isEmpty else {
                throw CreatorError.noFiles
            }

            guard selectedFiles.count <= 20 else {
                throw CreatorError.tooManyFiles
            }

            var payloads: [BLModExportPayload] = []
            var totalSize = 0
            var usedNames = Set<String>()

            for url in selectedFiles {
                let fileName = url.lastPathComponent

                guard usedNames.insert(fileName).inserted else {
                    throw CreatorError.duplicateName
                }

                let data = try Data(contentsOf: url)
                totalSize += data.count

                guard totalSize <= 100 * 1024 * 1024 else {
                    throw CreatorError.tooLarge
                }

                payloads.append(
                    BLModExportPayload(
                        fileName: fileName,
                        base64: data.base64EncodedString()
                    )
                )
            }

            let package = BLModExportPackage(
                format: "bedrockmc.blmod",
                formatVersion: 1,
                id: UUID().uuidString,
                name: name.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ),
                version: version.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ),
                author: author.isEmpty ? nil : author,
                description: description.isEmpty ? nil : description,
                payloads: payloads
            )

            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

            let packageData = try encoder.encode(package)

            let temporaryURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
                .appendingPathExtension("blmod")

            try packageData.write(
                to: temporaryURL,
                options: .atomic
            )

            do {
                try manager.importAddon(from: temporaryURL)
            } catch {
                try? FileManager.default.removeItem(at: temporaryURL)
                throw error
            }

            let documents = FileManager.default.urls(
                for: .documentDirectory,
                in: .userDomainMask
            )[0]

            outputURL = documents
                .appendingPathComponent("Addons")
                .appendingPathComponent(temporaryURL.lastPathComponent)

            try? FileManager.default.removeItem(at: temporaryURL)

        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Errors

private enum CreatorError: LocalizedError {
    case unsupportedFile
    case noFiles
    case tooManyFiles
    case duplicateName
    case tooLarge

    var errorDescription: String? {
        switch self {
        case .unsupportedFile:
            return "対応していないファイル形式です。"
        case .noFiles:
            return "ファイルを1つ以上選択してください。"
        case .tooManyFiles:
            return "一度に選べるファイルは20個までです。"
        case .duplicateName:
            return "同じ名前のファイルが複数選択されています。"
        case .tooLarge:
            return "合計ファイルサイズが100MBを超えています。"
        }
    }
}
