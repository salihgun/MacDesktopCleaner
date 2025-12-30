//
//  FileMetadataService.swift
//  tidey
//

import Foundation
import UniformTypeIdentifiers

class FileMetadataService {
    static let shared = FileMetadataService()

    private init() {}

    func getFileSize(_ url: URL) -> Int64 {
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            return attributes[.size] as? Int64 ?? 0
        } catch {
            return 0
        }
    }

    func getFileType(_ url: URL) -> String {
        if let type = UTType(filenameExtension: url.pathExtension) {
            return type.identifier
        }
        return url.pathExtension
    }

    func isHiddenFile(_ url: URL) -> Bool {
        let filename = url.lastPathComponent
        if filename.hasPrefix(".") { return true }
        if filename == ".DS_Store" { return true }
        if filename == ".localized" { return true }

        do {
            let resourceValues = try url.resourceValues(forKeys: [.isHiddenKey])
            return resourceValues.isHidden ?? false
        } catch {
            return false
        }
    }

    func isDirectory(_ url: URL) -> Bool {
        var isDir: ObjCBool = false
        FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir)
        return isDir.boolValue
    }

    func shouldTrack(_ url: URL) -> Bool {
        guard !isHiddenFile(url) else { return false }
        guard !isDirectory(url) else { return false }
        guard FileManager.default.fileExists(atPath: url.path) else { return false }
        return true
    }

    func createTrackedFile(from url: URL) -> TrackedFile? {
        guard shouldTrack(url) else { return nil }

        return TrackedFile(
            filePath: url.path,
            dateAdded: Date(),
            fileSize: getFileSize(url),
            fileType: getFileType(url)
        )
    }
}
