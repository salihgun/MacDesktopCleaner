//
//  TrackedFile.swift
//  tidey
//

import Foundation

struct TrackedFile: Identifiable, Equatable {
    let id: UUID
    let filePath: String
    let dateAdded: Date
    var fileSize: Int64
    var fileType: String

    init(
        id: UUID = UUID(),
        filePath: String,
        dateAdded: Date = Date(),
        fileSize: Int64 = 0,
        fileType: String = ""
    ) {
        self.id = id
        self.filePath = filePath
        self.dateAdded = dateAdded
        self.fileSize = fileSize
        self.fileType = fileType
    }

    var fileName: String {
        URL(fileURLWithPath: filePath).lastPathComponent
    }

    var fileURL: URL {
        URL(fileURLWithPath: filePath)
    }

    var sourceFolder: String {
        let path = URL(fileURLWithPath: filePath).deletingLastPathComponent().path
        if path.contains("Desktop") {
            return "Desktop"
        } else if path.contains("Downloads") {
            return "Downloads"
        } else {
            return URL(fileURLWithPath: path).lastPathComponent
        }
    }

    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: fileSize, countStyle: .file)
    }

    static func == (lhs: TrackedFile, rhs: TrackedFile) -> Bool {
        lhs.id == rhs.id
    }
}
