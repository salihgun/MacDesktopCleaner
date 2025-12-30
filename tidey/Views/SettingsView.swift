//
//  SettingsView.swift
//  tidey
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var showFolderPicker = false

    var body: some View {
        Form {
            // Folders Section
            Section("Monitored Folders") {
                ForEach(appState.customFolders, id: \.self) { folder in
                    HStack {
                        Image(systemName: "folder.fill")
                            .foregroundColor(.blue)
                        Text(folderDisplayName(folder))
                            .lineLimit(1)
                        Spacer()
                        Button(action: {
                            appState.removeCustomFolder(folder)
                        }) {
                            Image(systemName: "minus.circle.fill")
                                .foregroundColor(.red)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Button(action: {
                    showFolderPicker = true
                }) {
                    Label("Add Folder", systemImage: "plus")
                }
            }

            // Quick Toggles
            Section("Quick Access") {
                Toggle("Desktop", isOn: $appState.includeDesktop)
                Toggle("Downloads", isOn: $appState.includeDownloads)
            }

            // Kept Files
            Section("Keep Location") {
                HStack {
                    Text("Move kept files to:")
                    Spacer()
                    Text(folderDisplayName(appState.keptFilesPath))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            // About Section
            Section("About") {
                HStack {
                    Text("Tidey")
                    Spacer()
                    Text("v\(appVersion)")
                        .foregroundColor(.secondary)
                }

                HStack {
                    Text("Build")
                    Spacer()
                    Text(buildNumber)
                        .foregroundColor(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 350, height: 380)
        .fileImporter(
            isPresented: $showFolderPicker,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                appState.addCustomFolder(url.path)
            }
        }
    }

    private func folderDisplayName(_ path: String) -> String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        if path.hasPrefix(home) {
            return "~" + path.dropFirst(home.count)
        }
        return URL(fileURLWithPath: path).lastPathComponent
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}

#Preview {
    SettingsView()
        .environmentObject(AppState())
}
