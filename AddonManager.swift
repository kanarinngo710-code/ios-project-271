import Foundation
import SwiftUI

struct BLModPackage: Codable {
    let format: String
    let formatVersion: Int
    let id: String
    let name: String
    let version: String
    let author: String?
    let description: String?
    let payloads: [BLModPayload]
}

struct BLModPayload: Codable {
    let fileName: String
    let base64: String
}

@MainActor
final class AddonManager: ObservableObject {
    @Published var addons: [Addon] = []

    private let folderName = "Addons"
    private let maximumPackageSize = 120 * 1024 * 1024
    private let maximumPayloadCount = 20

    private var addonFolder: URL {
        let documents = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        )[0]

        return documents.appendingPathComponent(folderName)
    }

    private var preparedFolder: URL {
        addonFolder.appendingPathComponent("Prepared")
    }

    private var metadataURL: URL {
        addonFolder.appendingPathComponent("addons.json")
    }

    init() {
        createFolders()
        loadAddons()
    }

    private func createFolders() {
        try? FileManager.default.createDirectory(
            at: addonFolder,
            withIntermediateDirectories: true
        )

        try? FileManager.default.createDirectory(
            at: preparedFolder,
            withIntermediateDirectories: true
        )
    }

    // MARK: - Import

    func importAddon(from sourceURL: URL) throws {
        let hasAccess = sourceURL.startAccessingSecurityScopedResource()

        defer {
            if hasAccess {
                sourceURL.stopAccessingSecurityScopedResource()
            }
        }

        if sourceURL.pathExtension.lowercased() == "blmod" {
            try importBLMod(from: sourceURL)
        } else {
            try importRegularFile(from: sourceURL)
        }
    }

    private func importRegularFile(from sourceURL: URL) throws {
        let fileName = sourceURL.lastPathComponent
        let destination = addonFolder.appendingPathComponent(fileName)

        removeExistingAddon(withFileName: fileName)

        try FileManager.default.copyItem(
            at: sourceURL,
            to: destination
        )

        let addon = Addon(
            name: sourceURL.deletingPathExtension().lastPathComponent,
            fileName: fileName,
            fileType: sourceURL.pathExtension.lowercased()
        )

        addons.append(addon)
        saveAddons()
    }

    private func importBLMod(from sourceURL: URL) throws {
        let attributes = try FileManager.default.attributesOfItem(
            atPath: sourceURL.path
        )

        let fileSize = (attributes[.size] as? NSNumber)?.intValue ?? 0

        guard fileSize > 0, fileSize <= maximumPackageSize else {
            throw BLModError.invalidPackageSize
        }

        let data = try Data(contentsOf: sourceURL)

        let package = try JSONDecoder().decode(
            BLModPackage.self,
            from: data
        )

        guard package.format == "bedrockmc.blmod" else {
            throw BLModError.invalidFormat
        }

        guard package.formatVersion == 1 else {
            throw BLModError.unsupportedVersion
        }

        guard !package.name.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty else {
            throw BLModError.invalidName
        }

        guard !package.payloads.isEmpty,
              package.payloads.count <= maximumPayloadCount else {
            throw BLModError.invalidPayloadCount
        }

        let allowedExtensions: Set<String> = [
            "mcpack",
            "mcaddon",
            "mcworld"
        ]

        let packageFolderName = UUID().uuidString
        let destinationFolder = preparedFolder.appendingPathComponent(
            packageFolderName
        )

        let packageFileName = sourceURL.lastPathComponent
        let packageDestination = addonFolder.appendingPathComponent(
            packageFileName
        )

        var extractedNames: [String] = []

        do {
            try FileManager.default.createDirectory(
                at: destinationFolder,
                withIntermediateDirectories: true
            )

            for payload in package.payloads {
                let safeName = URL(
                    fileURLWithPath: payload.fileName
                ).lastPathComponent

                guard safeName == payload.fileName,
                      !safeName.isEmpty else {
                    throw BLModError.invalidFileName
                }

                let fileExtension = URL(
                    fileURLWithPath: safeName
                ).pathExtension.lowercased()

                guard allowedExtensions.contains(fileExtension) else {
                    throw BLModError.unsupportedPayload
                }

                guard !extractedNames.contains(safeName) else {
                    throw BLModError.duplicateFile
                }

                guard let payloadData = Data(
                    base64Encoded: payload.base64
                ) else {
                    throw BLModError.invalidPayload
                }

                let destination = destinationFolder.appendingPathComponent(
                    safeName
                )

                try payloadData.write(
                    to: destination,
                    options: .atomic
                )

                extractedNames.append(safeName)
            }

            removeExistingAddon(withFileName: packageFileName)

            try data.write(
                to: packageDestination,
                options: .atomic
            )

            let addon = Addon(
                name: package.name,
                fileName: packageFileName,
                fileType: "blmod",
                packageAuthor: package.author,
                packageVersion: package.version,
                packageDescription: package.description,
                packageFolderName: packageFolderName,
                payloadFileNames: extractedNames
            )

            addons.append(addon)
            saveAddons()

        } catch {
            try? FileManager.default.removeItem(
                at: destinationFolder
            )
            throw error
        }
    }

    // MARK: - Update

    func updateAddon(_ updatedAddon: Addon) {
        guard let index = addons.firstIndex(
            where: { $0.id == updatedAddon.id }
        ) else {
            return
        }

        addons[index] = updatedAddon
        saveAddons()
    }

    func updateBLModMetadata(
        for addon: Addon,
        name: String,
        version: String,
        author: String,
        description: String
    ) throws {
        guard addon.fileType.lowercased() == "blmod" else {
            throw BLModError.invalidFormat
        }

        let cleanName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !cleanName.isEmpty else {
            throw BLModError.invalidName
        }

        let fileURL = addonFolder.appendingPathComponent(
            addon.fileName
        )

        let originalData = try Data(contentsOf: fileURL)

        let originalPackage = try JSONDecoder().decode(
            BLModPackage.self,
            from: originalData
        )

        let updatedPackage = BLModPackage(
            format: originalPackage.format,
            formatVersion: originalPackage.formatVersion,
            id: originalPackage.id,
            name: cleanName,
            version: version,
            author: author.isEmpty ? nil : author,
            description: description.isEmpty ? nil : description,
            payloads: originalPackage.payloads
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        let updatedData = try encoder.encode(updatedPackage)

        guard updatedData.count <= maximumPackageSize else {
            throw BLModError.invalidPackageSize
        }

        try updatedData.write(
            to: fileURL,
            options: .atomic
        )

        var updatedAddon = addon
        updatedAddon.name = cleanName
        updatedAddon.packageVersion = version
        updatedAddon.packageAuthor = author.isEmpty ? nil : author
        updatedAddon.packageDescription = description.isEmpty ? nil : description

        updateAddon(updatedAddon)
    }

    // MARK: - Export / Prepared Files

    func payloadURLs(for addon: Addon) -> [URL] {
        guard let folderName = addon.packageFolderName else {
            return []
        }

        let folder = preparedFolder.appendingPathComponent(folderName)

        return addon.payloadFileNames.map {
            folder.appendingPathComponent($0)
        }.filter {
            FileManager.default.fileExists(atPath: $0.path)
        }
    }

    // MARK: - Delete

    func deleteAddon(_ addon: Addon) {
        let fileURL = addonFolder.appendingPathComponent(
            addon.fileName
        )

        try? FileManager.default.removeItem(at: fileURL)

        if let folderName = addon.packageFolderName {
            let folder = preparedFolder.appendingPathComponent(
                folderName
            )

            try? FileManager.default.removeItem(at: folder)
        }

        addons.removeAll { $0.id == addon.id }
        saveAddons()
    }

    private func removeExistingAddon(withFileName fileName: String) {
        let existing = addons.filter {
            $0.fileName == fileName
        }

        for addon in existing {
            if let folderName = addon.packageFolderName {
                let folder = preparedFolder.appendingPathComponent(
                    folderName
                )

                try? FileManager.default.removeItem(at: folder)
            }

            addons.removeAll { $0.id == addon.id }
        }

        let oldFile = addonFolder.appendingPathComponent(fileName)
        try? FileManager.default.removeItem(at: oldFile)
    }

    // MARK: - Persistence

    private func loadAddons() {
        guard
            let data = try? Data(contentsOf: metadataURL),
            let saved = try? JSONDecoder().decode(
                [Addon].self,
                from: data
            )
        else {
            return
        }

        addons = saved.filter {
            FileManager.default.fileExists(
                atPath: addonFolder
                    .appendingPathComponent($0.fileName)
                    .path
            )
        }
    }

    private func saveAddons() {
        guard let data = try? JSONEncoder().encode(addons) else {
            return
        }

        try? data.write(
            to: metadataURL,
            options: .atomic
        )
    }
}

enum BLModError: LocalizedError {
    case invalidPackageSize
    case invalidFormat
    case unsupportedVersion
    case invalidName
    case invalidPayloadCount
    case invalidFileName
    case unsupportedPayload
    case invalidPayload
    case duplicateFile

    var errorDescription: String? {
        switch self {
        case .invalidPackageSize:
            return "パッケージのサイズが不正です。"
        case .invalidFormat:
            return "BLMod形式ではありません。"
        case .unsupportedVersion:
            return "対応していないBLModバージョンです。"
        case .invalidName:
            return "パッケージ名がありません。"
        case .invalidPayloadCount:
            return "パッケージ内のファイル数が不正です。"
        case .invalidFileName:
            return "ファイル名が不正です。"
        case .unsupportedPayload:
            return "対応していないファイル形式です。"
        case .invalidPayload:
            return "ファイルデータを読み込めません。"
        case .duplicateFile:
            return "同じ名前のファイルが重複しています。"
        }
    }
}
