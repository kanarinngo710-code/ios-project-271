import Foundation

struct Addon: Identifiable, Codable {
    var id: UUID
    var name: String
    var fileName: String
    var fileType: String
    var dateAdded: Date

    init(
        name: String,
        fileName: String,
        fileType: String
    ) {
        self.id = UUID()
        self.name = name
        self.fileName = fileName
        self.fileType = fileType
        self.dateAdded = Date()
    }
}
