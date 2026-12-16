
import Foundation
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class AddonManager: ObservableObject {
    @Published var addons: [Addon] = []

    private let folderName = "Addons"

    private var addonFolder: URL {
        let documents = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        )[0]

        return documents.appendingPathComponent(folderName)
    }

    init() {
        createFolder()
        loadAddons()
    }

    private func createFolder() {
        try? FileManager.default.createDirectory(
            at: addonFolder,
            withIntermediateDirectories: true
        )
    }

    func importAddon(from sourceURL: URL) throws {
        let hasAccess = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if hasAccess {
                sourceURL.stopAccessingSecurityScopedResource()
            }
        }

        let fileName = sourceURL.lastPathComponent
        let destination = addonFolder.appendingPathComponent(fileName)

        if FileManager.default.fileExists(atPath: destination.path) {
            try FileManager.default.removeItem(at: destination)
        }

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

    func deleteAddon(_ addon: Addon) {
        let fileURL = addonFolder.appendingPathComponent(addon.fileName)

        try? FileManager.default.removeItem(at: fileURL)
        addons.removeAll { $0.id == addon.id }
        saveAddons()
    }

    private func loadAddons() {
        let metadataURL = addonFolder.appendingPathComponent("addons.json")

        guard
            let data = try? Data(contentsOf: metadataURL),
            let saved = try? JSONDecoder().decode([Addon].self, from: data)
        else {
            return
        }

        addons = saved.filter {
            FileManager.default.fileExists(
                atPath: addonFolder.appendingPathComponent($0.fileName).path
            )
        }
    }

    private func saveAddons() {
        let metadataURL = addonFolder.appendingPathComponent("addons.json")

        guard let data = try? JSONEncoder().encode(addons) else {
            return
        }

        try? data.write(to: metadataURL, options: .atomic)
    }
}
