//
//  MenuBarView.swift
//  tidey
//

import SwiftUI
import QuickLookUI

struct MenuBarView: View {
    @EnvironmentObject var appState: AppState

    // Animation states
    @State private var previewOffset: CGFloat = 0
    @State private var previewOpacity: Double = 1
    @State private var previewScale: CGFloat = 1
    @State private var overlayColor: Color = .clear
    @State private var showCheckmark: Bool = false
    @State private var showTrash: Bool = false
    @State private var isAnimating: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView
                .padding(.horizontal, 12)
                .padding(.top, 12)
                .padding(.bottom, 8)

            Divider()

            if appState.hasFiles {
                // Preview area
                previewArea

                Divider()

                // File list
                fileListView

                Divider()
            } else {
                emptyState
            }

            // Footer
            footerView
                .padding(12)
        }
        .frame(width: 320, height: 480)
        .onAppear {
            appState.scanFiles()
        }
    }

    // MARK: - Header

    private var headerView: some View {
        HStack {
            Image(systemName: "tray.full.fill")
                .foregroundColor(.accentColor)

            Text("Tidey")
                .font(.headline)

            Spacer()

            Text("\(appState.files.count) files")
                .font(.caption)
                .foregroundColor(.secondary)
                .contentTransition(.numericText())
                .animation(.spring(duration: 0.3), value: appState.files.count)
        }
    }

    // MARK: - Preview Area

    private var previewArea: some View {
        VStack(spacing: 8) {
            if let file = appState.currentFile {
                // Animated Preview Container
                ZStack {
                    // Preview
                    SmartPreviewView(url: file.fileURL)
                        .frame(height: 180)
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                    // Color overlay for animation
                    RoundedRectangle(cornerRadius: 8)
                        .fill(overlayColor.opacity(0.4))

                    // Checkmark animation (Keep)
                    if showCheckmark {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.white)
                            .transition(.scale.combined(with: .opacity))
                    }

                    // Trash animation (Delete)
                    if showTrash {
                        Image(systemName: "trash.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.white)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .offset(x: previewOffset)
                .opacity(previewOpacity)
                .scaleEffect(previewScale)
                .padding(.horizontal, 12)
                .padding(.top, 8)

                // File info
                VStack(spacing: 2) {
                    Text(file.fileName)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .lineLimit(1)

                    Text("\(file.sourceFolder) • \(file.formattedSize)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 12)
                .opacity(previewOpacity)

                // Action buttons
                HStack(spacing: 12) {
                    Button(action: animateDelete) {
                        Label("Delete", systemImage: "trash")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .disabled(isAnimating)

                    Button(action: animateKeep) {
                        Label("Keep", systemImage: "folder.badge.plus")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isAnimating)
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
            }
        }
    }

    // MARK: - Animations

    private func animateDelete() {
        guard !isAnimating else { return }
        isAnimating = true

        // Show trash icon and red overlay
        withAnimation(.spring(duration: 0.2)) {
            overlayColor = .red
            showTrash = true
            previewScale = 0.95
        }

        // Slide left and fade out
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            withAnimation(.easeIn(duration: 0.25)) {
                previewOffset = -350
                previewOpacity = 0
                previewScale = 0.8
            }
        }

        // Perform delete and reset
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            appState.deleteCurrentFile()
            resetAnimationState()

            // Animate new file in
            previewOffset = 350
            withAnimation(.spring(duration: 0.3)) {
                previewOffset = 0
                previewOpacity = 1
                previewScale = 1
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                isAnimating = false
            }
        }
    }

    private func animateKeep() {
        guard !isAnimating else { return }
        isAnimating = true

        // Show checkmark and green overlay
        withAnimation(.spring(duration: 0.2)) {
            overlayColor = .green
            showCheckmark = true
            previewScale = 1.05
        }

        // Slide right and fade out
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            withAnimation(.easeIn(duration: 0.25)) {
                previewOffset = 350
                previewOpacity = 0
                previewScale = 0.8
            }
        }

        // Perform keep and reset
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            appState.keepCurrentFile()
            resetAnimationState()

            // Animate new file in
            previewOffset = -350
            withAnimation(.spring(duration: 0.3)) {
                previewOffset = 0
                previewOpacity = 1
                previewScale = 1
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                isAnimating = false
            }
        }
    }

    private func resetAnimationState() {
        overlayColor = .clear
        showCheckmark = false
        showTrash = false
        previewOpacity = 1
        previewScale = 1
    }

    // MARK: - File List

    private var fileListView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(Array(appState.files.enumerated()), id: \.element.id) { index, file in
                        FileRowView(
                            file: file,
                            isSelected: index == appState.currentIndex
                        )
                        .id(index)
                        .onTapGesture {
                            appState.selectFile(at: index)
                        }
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))
                    }
                }
                .padding(.vertical, 4)
                .animation(.spring(duration: 0.3), value: appState.files.count)
            }
            .frame(height: 120)
            .onChange(of: appState.currentIndex) { _, newIndex in
                withAnimation(.spring(duration: 0.3)) {
                    proxy.scrollTo(newIndex, anchor: .center)
                }
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 50))
                .foregroundColor(.green)
                .transition(.scale.combined(with: .opacity))

            Text("All clean!")
                .font(.headline)
                .foregroundColor(.primary)

            Text("No files to review")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Button("Scan Again") {
                appState.scanFiles()
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
        .transition(.opacity.combined(with: .scale))
    }

    // MARK: - Footer

    private var footerView: some View {
        HStack {
            SettingsLink {
                Image(systemName: "gear")
            }
            .buttonStyle(.plain)

            Spacer()

            Button(action: appState.scanFiles) {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.plain)
            .foregroundColor(.secondary)

            Spacer()

            Button(action: {
                NSApplication.shared.terminate(nil)
            }) {
                Image(systemName: "power")
            }
            .buttonStyle(.plain)
            .foregroundColor(.secondary)
        }
    }
}

// MARK: - File Row

struct FileRowView: View {
    let file: TrackedFile
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 8) {
            // Thumbnail
            FileThumbnailView(url: file.fileURL)
                .frame(width: 32, height: 32)
                .clipShape(RoundedRectangle(cornerRadius: 4))

            // Info
            VStack(alignment: .leading, spacing: 1) {
                Text(file.fileName)
                    .font(.caption)
                    .lineLimit(1)

                Text(file.formattedSize)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Source badge
            Text(file.sourceFolder)
                .font(.caption2)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.secondary.opacity(0.2))
                .clipShape(Capsule())
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(isSelected ? Color.accentColor.opacity(0.2) : Color.clear)
        .contentShape(Rectangle())
        .animation(.easeInOut(duration: 0.2), value: isSelected)
    }
}

#Preview {
    MenuBarView()
        .environmentObject(AppState())
}
