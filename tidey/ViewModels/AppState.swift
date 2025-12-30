//
//  AppState.swift
//  tidey
//

import Foundation
import SwiftUI
import Combine

@MainActor
class AppState: ObservableObject {
    @Published var files: [TrackedFile] = []
    @Published var currentIndex: Int = 0

    @Published var includeDesktop: Bool = true {
        didSet {
            UserDefaults.standard.set(includeDesktop, forKey: "includeDesktop")
            scanFiles()
        }
    }

    @Published var includeDownloads: Bool = false {
        didSet {
            UserDefaults.standard.set(includeDownloads, forKey: "includeDownloads")
            scanFiles()
        }
    }

    @Published var customFolders: [String] = [] {
        didSet {
            UserDefaults.standard.set(customFolders, forKey: "customFolders")
            scanFiles()
        }
    }

    @Published var keptFilesPath: String

    private let fileManager = FileManager.default
    private let metadataService = FileMetadataService.shared

    var currentFile: TrackedFile? {
        guard currentIndex >= 0 && currentIndex < files.count else { return nil }
        return files[currentIndex]
    }

    var hasFiles: Bool {
        !files.isEmpty
    }

    var monitoredFolders: [String] {
        var folders: [String] = []
        if includeDesktop {
            folders.append(desktopPath)
        }
        if includeDownloads {
            folders.append(downloadsPath)
        }
        folders.append(contentsOf: customFolders)
        return folders
    }

    private var desktopPath: String {
        fileManager.homeDirectoryForCurrentUser.appendingPathComponent("Desktop").path
    }

    private var downloadsPath: String {
        fileManager.homeDirectoryForCurrentUser.appendingPathComponent("Downloads").path
    }

    init() {
        // Load saved preferences
        self.includeDesktop = UserDefaults.standard.object(forKey: "includeDesktop") as? Bool ?? true
        self.includeDownloads = UserDefaults.standard.bool(forKey: "includeDownloads")
        self.customFolders = UserDefaults.standard.stringArray(forKey: "customFolders") ?? []
        self.keptFilesPath = fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent("Documents/Kept").path
        scanFiles()
    }

    func scanFiles() {
        files = []
        currentIndex = 0

        for folderPath in monitoredFolders {
            let folderURL = URL(fileURLWithPath: folderPath)
            print("Scanning: \(folderPath)")

            do {
                let contents = try fileManager.contentsOfDirectory(
                    at: folderURL,
                    includingPropertiesForKeys: [.isDirectoryKey, .isHiddenKey, .fileSizeKey, .contentModificationDateKey],
                    options: [.skipsHiddenFiles]
                )
                print("Found \(contents.count) items")

                for url in contents {
                    if let file = metadataService.createTrackedFile(from: url) {
                        files.append(file)
                    }
                }
            } catch {
                print("Error scanning \(folderPath): \(error)")
            }
        }

        print("Total files: \(files.count)")
        // Sort by modification date (newest first)
        files.sort {
            let date1 = (try? $0.fileURL.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? Date.distantPast
            let date2 = (try? $1.fileURL.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? Date.distantPast
            return date1 > date2
        }
    }

    func addCustomFolder(_ path: String) {
        guard !customFolders.contains(path) else { return }
        guard path != desktopPath && path != downloadsPath else { return }
        customFolders.append(path)
    }

    func removeCustomFolder(_ path: String) {
        customFolders.removeAll { $0 == path }
    }

    func deleteCurrentFile() {
        guard let file = currentFile else { return }

        do {
            try fileManager.trashItem(at: file.fileURL, resultingItemURL: nil)
            files.remove(at: currentIndex)
            if currentIndex >= files.count {
                currentIndex = max(0, files.count - 1)
            }
        } catch {
            print("Failed to delete: \(error)")
        }
    }

    func keepCurrentFile() {
        guard let file = currentFile else { return }

        do {
            // Create kept folder if needed
            var destDir = URL(fileURLWithPath: keptFilesPath)
            let calendar = Calendar.current
            let year = String(calendar.component(.year, from: Date()))
            let monthFormatter = DateFormatter()
            monthFormatter.dateFormat = "MMMM"
            let month = monthFormatter.string(from: Date())

            destDir = destDir.appendingPathComponent(year).appendingPathComponent(month)

            if !fileManager.fileExists(atPath: destDir.path) {
                try fileManager.createDirectory(at: destDir, withIntermediateDirectories: true)
            }

            var destURL = destDir.appendingPathComponent(file.fileName)

            // Handle duplicates
            var counter = 1
            let name = file.fileURL.deletingPathExtension().lastPathComponent
            let ext = file.fileURL.pathExtension

            while fileManager.fileExists(atPath: destURL.path) {
                destURL = destDir.appendingPathComponent("\(name) (\(counter)).\(ext)")
                counter += 1
            }

            try fileManager.moveItem(at: file.fileURL, to: destURL)
            files.remove(at: currentIndex)
            if currentIndex >= files.count {
                currentIndex = max(0, files.count - 1)
            }
        } catch {
            print("Failed to keep: \(error)")
        }
    }

    func selectFile(at index: Int) {
        guard index >= 0 && index < files.count else { return }
        currentIndex = index
    }

    func nextFile() {
        if currentIndex < files.count - 1 {
            currentIndex += 1
        }
    }

    func previousFile() {
        if currentIndex > 0 {
            currentIndex -= 1
        }
    }
}
