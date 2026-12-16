import Foundation

struct Addon: Identifiable, Codable {
    var id: UUID
    var name: String
    var fileName: String
    var fileType: String
    var dateAdded: Date

    var packageAuthor: String?
    var packageVersion: String?
    var packageDescription: String?
    var packageFolderName: String?
    var payloadFileNames: [String]

    // ランチャー内の管理情報
    var isEnabled: Bool
    var category: String

    init(
        name: String,
        fileName: String,
        fileType: String,
        packageAuthor: String? = nil,
        packageVersion: String? = nil,
        packageDescription: String? = nil,
        packageFolderName: String? = nil,
        payloadFileNames: [String] = [],
        isEnabled: Bool = true,
        category: String = "未分類"
    ) {
        self.id = UUID()
        self.name = name
        self.fileName = fileName
        self.fileType = fileType
        self.dateAdded = Date()
        self.packageAuthor = packageAuthor
        self.packageVersion = packageVersion
        self.packageDescription = packageDescription
        self.packageFolderName = packageFolderName
        self.payloadFileNames = payloadFileNames
        self.isEnabled = isEnabled
        self.category = category
    }

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case fileName
        case fileType
        case dateAdded
        case packageAuthor
        case packageVersion
        case packageDescription
        case packageFolderName
        case payloadFileNames
        case isEnabled
        case category
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        fileName = try container.decode(String.self, forKey: .fileName)
        fileType = try container.decode(String.self, forKey: .fileType)
        dateAdded = try container.decode(Date.self, forKey: .dateAdded)

        packageAuthor = try container.decodeIfPresent(
            String.self, forKey: .packageAuthor
        )
        packageVersion = try container.decodeIfPresent(
            String.self, forKey: .packageVersion
        )
        packageDescription = try container.decodeIfPresent(
            String.self, forKey: .packageDescription
        )
        packageFolderName = try container.decodeIfPresent(
            String.self, forKey: .packageFolderName
        )
        payloadFileNames = try container.decodeIfPresent(
            [String].self, forKey: .payloadFileNames
        ) ?? []

        // 旧バージョンの保存データにも対応
        isEnabled = try container.decodeIfPresent(
            Bool.self, forKey: .isEnabled
        ) ?? true

        category = try container.decodeIfPresent(
            String.self, forKey: .category
        ) ?? "未分類"
    }
}
