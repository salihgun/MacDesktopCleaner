# Tidey - MVP Specification

> A macOS menubar app that helps you make quick decisions about temporary files on your Desktop and Downloads folder.

---

## Core Concept

Files on Desktop/Downloads have a **shelf life**. After a certain period, you're prompted to review them with a fast, visual interface. Swipe to decide: delete or keep.

---

## MVP Features

### 1. Menubar Presence

- Simple menubar icon (a small broom or folder icon)
- Badge showing count of files pending review
- Click opens dropdown with:
  - "X files to review"
  - "Review Now" button
  - "Settings" link

### 2. Folder Monitoring

Monitor two folders by default:
- `~/Desktop`
- `~/Downloads`

Track metadata for each file:
- `filePath: URL`
- `dateAdded: Date` (when first detected)
- `lastOpened: Date?` (from file system metadata)
- `fileSize: Int64`
- `fileType: String` (UTI or extension)
- `status: FileStatus` (.pending, .kept, .markedForDeletion)

### 3. Expiration Rules (Simple)

| File Type | Default Lifespan |
|-----------|------------------|
| Screenshots | 7 days |
| Downloads (all) | 14 days |
| Screen recordings | 7 days |
| Other | 14 days |

No complex rules for MVP - just these defaults.

### 4. Review Interface (The Core Feature)

A focused window for making fast decisions.

```
┌────────────────────────────────────────────────────────────────┐
│                                                    [×]         │
│  12 files to review                                            │
├────────────────────────────────────────────────────────────────┤
│                                                                │
│         ┌──────────────────────────────────┐                   │
│         │                                  │                   │
│         │                                  │                   │
│         │         FILE PREVIEW             │                   │
│         │         (Quick Look)             │                   │
│         │                                  │                   │
│         │                                  │                   │
│         └──────────────────────────────────┘                   │
│                                                                │
│         Screenshot 2024-12-23 at 14.32.45.png                  │
│         Desktop • 4 days old • 2.3 MB                          │
│         Never opened                                           │
│                                                                │
│   ┌─────────────┐                    ┌─────────────┐           │
│   │   DELETE    │                    │    KEEP     │           │
│   │     ⌫      │                    │     ↵       │           │
│   └─────────────┘                    └─────────────┘           │
│                                                                │
│                        [Skip - ↓]                              │
│                                                                │
│   ┌────┐ ┌────┐ ┌────┐ ┌────┐ ┌────┐ ┌────┐ ┌────┐ ┌────┐    │
│   │ 1  │ │ 2  │ │ 3  │ │ 4  │ │ 5  │ │ 6  │ │ 7  │ │... │    │
│   └────┘ └────┘ └────┘ └────┘ └────┘ └────┘ └────┘ └────┘    │
│              ↑ current                                         │
│                                                                │
├────────────────────────────────────────────────────────────────┤
│  Deleted: 3 (12.4 MB)    Kept: 2         [Finish Review]      │
└────────────────────────────────────────────────────────────────┘
```

#### Keyboard Shortcuts

| Action | Key | Alternative |
|--------|-----|-------------|
| Delete | `⌫` (Backspace) | `←` Arrow |
| Keep | `↵` (Return) | `→` Arrow |
| Skip | `↓` Arrow | `Space` |
| Open file | `O` | Double-click preview |
| Reveal in Finder | `⌘ + R` | - |
| Quit review | `Esc` | - |

#### File Context Display

Show helpful metadata:
- Age: "4 days old"
- Size: "2.3 MB"  
- Access: "Never opened" / "Opened 3 times" / "Last opened yesterday"
- Source folder: "Desktop" / "Downloads"

### 5. Actions

**Delete**: 
- Move to Trash (not permanent delete)
- Batch all deletions at end of review session

**Keep**:
- Move to `~/Documents/Kept/` (default)
- Organize by: `~/Documents/Kept/2024/December/`
- Remove from monitoring

**Skip**:
- Leave for next review
- Don't reset the age counter

### 6. Settings (Minimal)

```
┌─────────────────────────────────────────────────┐
│  Tidey Settings                                 │
├─────────────────────────────────────────────────┤
│                                                 │
│  MONITORED FOLDERS                              │
│  ☑ Desktop                                      │
│  ☑ Downloads                                    │
│  [+ Add Folder]                                 │
│                                                 │
│  EXPIRATION                                     │
│  Screenshots expire after: [7 days ▼]           │
│  Other files expire after: [14 days ▼]          │
│                                                 │
│  KEPT FILES                                     │
│  Move kept files to: [~/Documents/Kept ▼]       │
│  ☑ Organize by year/month                       │
│                                                 │
│  NOTIFICATIONS                                  │
│  Remind me: [Weekly on Monday ▼]                │
│  At: [9:00 AM ▼]                                │
│                                                 │
│  ☑ Launch at login                              │
│                                                 │
└─────────────────────────────────────────────────┘
```

---

## Technical Architecture

### Project Structure

```
Tidey/
├── TideyApp.swift                 # App entry point
├── AppDelegate.swift              # For menubar + background running
│
├── Models/
│   ├── TrackedFile.swift          # File model
│   ├── FileStatus.swift           # Enum: pending, kept, deleted
│   └── AppSettings.swift          # User preferences
│
├── Services/
│   ├── FileMonitorService.swift   # FSEvents wrapper
│   ├── FileMetadataService.swift  # Read file metadata
│   ├── StorageService.swift       # Core Data or JSON persistence
│   └── NotificationService.swift  # Schedule local notifications
│
├── Views/
│   ├── MenuBarView.swift          # Menubar dropdown
│   ├── ReviewWindow/
│   │   ├── ReviewWindowView.swift # Main review interface
│   │   ├── FilePreviewView.swift  # Quick Look integration
│   │   ├── FileInfoView.swift     # Metadata display
│   │   ├── ThumbnailStripView.swift
│   │   └── ActionButtonsView.swift
│   └── SettingsView.swift         # Preferences window
│
├── Utilities/
│   ├── FileTypeHelper.swift       # Determine file types
│   ├── DateFormatters.swift
│   └── KeyboardShortcuts.swift
│
└── Resources/
    └── Assets.xcassets            # Icons
```

### Key Dependencies

```swift
// Package.swift or via Xcode SPM

dependencies: [
    // Menubar helper (optional, can use native MenuBarExtra)
    // .package(url: "https://github.com/jordanbaird/Ice", from: "0.8.0"),
    
    // Hotkeys (optional)
    // .package(url: "https://github.com/soffes/HotKey", from: "0.1.3"),
    
    // For updates (direct distribution)
    .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.0.0"),
]
```

### Core Data Model (or simple JSON)

For MVP, JSON file storage is simpler:

```swift
// TrackedFile.swift
struct TrackedFile: Codable, Identifiable {
    let id: UUID
    let filePath: String
    let dateAdded: Date
    var lastOpened: Date?
    var fileSize: Int64
    var fileType: String
    var status: FileStatus
    var timesOpened: Int
    
    var age: Int {
        Calendar.current.dateComponents([.day], from: dateAdded, to: Date()).day ?? 0
    }
    
    var isExpired: Bool {
        age >= expirationDays
    }
    
    var expirationDays: Int {
        // Screenshots = 7 days, others = 14 days
        fileType.contains("screenshot") ? 7 : 14
    }
}

enum FileStatus: String, Codable {
    case pending
    case kept
    case markedForDeletion
    case skipped
}
```

### File Monitoring (FSEvents)

```swift
// FileMonitorService.swift
import Foundation

class FileMonitorService: ObservableObject {
    private var stream: FSEventStreamRef?
    private let paths: [String]
    
    @Published var detectedFiles: [URL] = []
    
    init(paths: [String]) {
        self.paths = paths
    }
    
    func startMonitoring() {
        var context = FSEventStreamContext(
            version: 0,
            info: Unmanaged.passUnretained(self).toOpaque(),
            retain: nil,
            release: nil,
            copyDescription: nil
        )
        
        let callback: FSEventStreamCallback = { (stream, info, numEvents, eventPaths, eventFlags, eventIds) in
            let service = Unmanaged<FileMonitorService>.fromOpaque(info!).takeUnretainedValue()
            let paths = Unmanaged<CFArray>.fromOpaque(eventPaths).takeUnretainedValue() as! [String]
            
            DispatchQueue.main.async {
                service.handleEvents(paths: paths)
            }
        }
        
        stream = FSEventStreamCreate(
            nil,
            callback,
            &context,
            paths as CFArray,
            FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
            1.0, // 1 second latency
            FSEventStreamCreateFlags(kFSEventStreamCreateFlagFileEvents)
        )
        
        if let stream = stream {
            FSEventStreamScheduleWithRunLoop(stream, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
            FSEventStreamStart(stream)
        }
    }
    
    func stopMonitoring() {
        if let stream = stream {
            FSEventStreamStop(stream)
            FSEventStreamInvalidate(stream)
            FSEventStreamRelease(stream)
        }
    }
    
    private func handleEvents(paths: [String]) {
        // Filter and add new files
        for path in paths {
            let url = URL(fileURLWithPath: path)
            if shouldTrack(url: url) {
                detectedFiles.append(url)
            }
        }
    }
    
    private func shouldTrack(url: URL) -> Bool {
        // Skip hidden files, .DS_Store, etc.
        let filename = url.lastPathComponent
        if filename.hasPrefix(".") { return false }
        if filename == ".DS_Store" { return false }
        if filename == ".localized" { return false }
        
        // Check if it's a file (not directory)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            return false
        }
        return !isDirectory.boolValue
    }
}
```

### Quick Look Preview Integration

```swift
// FilePreviewView.swift
import SwiftUI
import QuickLookUI

struct FilePreviewView: NSViewRepresentable {
    let url: URL
    
    func makeNSView(context: Context) -> QLPreviewView {
        let preview = QLPreviewView(frame: .zero, style: .normal)
        preview?.autostarts = true
        preview?.previewItem = url as QLPreviewItem
        return preview ?? QLPreviewView()
    }
    
    func updateNSView(_ nsView: QLPreviewView, context: Context) {
        nsView.previewItem = url as QLPreviewItem
    }
}
```

### Menubar Setup

```swift
// TideyApp.swift
import SwiftUI

@main
struct TideyApp: App {
    @StateObject private var appState = AppState()
    
    var body: some Scene {
        MenuBarExtra {
            MenuBarView()
                .environmentObject(appState)
        } label: {
            Label {
                Text("Tidey")
            } icon: {
                if appState.pendingCount > 0 {
                    Image(systemName: "tray.full.fill")
                } else {
                    Image(systemName: "tray.fill")
                }
            }
        }
        .menuBarExtraStyle(.window)
        
        Settings {
            SettingsView()
                .environmentObject(appState)
        }
        
        // Review window opened programmatically
        Window("Review Files", id: "review") {
            ReviewWindowView()
                .environmentObject(appState)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 600, height: 700)
    }
}
```

### Review Window Core Logic

```swift
// ReviewWindowView.swift
import SwiftUI

struct ReviewWindowView: View {
    @EnvironmentObject var appState: AppState
    @State private var currentIndex = 0
    @State private var deletedFiles: [TrackedFile] = []
    @State private var keptFiles: [TrackedFile] = []
    
    private var currentFile: TrackedFile? {
        guard currentIndex < appState.expiredFiles.count else { return nil }
        return appState.expiredFiles[currentIndex]
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView
            
            Divider()
            
            // Preview area
            if let file = currentFile {
                filePreviewSection(file: file)
            } else {
                completionView
            }
            
            Divider()
            
            // Thumbnail strip
            thumbnailStrip
            
            Divider()
            
            // Footer with stats
            footerView
        }
        .frame(minWidth: 600, minHeight: 700)
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear {
            setupKeyboardHandling()
        }
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        HStack {
            Text("\(appState.expiredFiles.count) files to review")
                .font(.headline)
            Spacer()
            Button(action: { /* close */ }) {
                Image(systemName: "xmark")
            }
            .buttonStyle(.plain)
        }
        .padding()
    }
    
    private func filePreviewSection(file: TrackedFile) -> some View {
        VStack(spacing: 16) {
            // Quick Look preview
            FilePreviewView(url: URL(fileURLWithPath: file.filePath))
                .frame(height: 350)
                .cornerRadius(8)
                .padding(.horizontal)
            
            // File info
            VStack(spacing: 4) {
                Text(URL(fileURLWithPath: file.filePath).lastPathComponent)
                    .font(.title3)
                    .fontWeight(.medium)
                
                Text("\(file.sourceFolder) • \(file.age) days old • \(file.formattedSize)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Text(file.accessDescription)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            // Action buttons
            HStack(spacing: 40) {
                Button(action: deleteCurrentFile) {
                    VStack {
                        Image(systemName: "trash")
                            .font(.title)
                        Text("Delete")
                        Text("⌫")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .buttonStyle(.plain)
                .frame(width: 100, height: 80)
                .background(Color.red.opacity(0.1))
                .cornerRadius(8)
                
                Button(action: keepCurrentFile) {
                    VStack {
                        Image(systemName: "folder.badge.plus")
                            .font(.title)
                        Text("Keep")
                        Text("↵")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .buttonStyle(.plain)
                .frame(width: 100, height: 80)
                .background(Color.green.opacity(0.1))
                .cornerRadius(8)
            }
            
            Button("Skip") {
                skipCurrentFile()
            }
            .buttonStyle(.plain)
            .foregroundColor(.secondary)
        }
        .padding()
    }
    
    private var thumbnailStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(appState.expiredFiles.enumerated()), id: \.element.id) { index, file in
                    ThumbnailView(file: file, isSelected: index == currentIndex)
                        .onTapGesture {
                            currentIndex = index
                        }
                }
            }
            .padding()
        }
        .frame(height: 80)
    }
    
    private var footerView: some View {
        HStack {
            Text("Deleted: \(deletedFiles.count) (\(totalDeletedSize))")
                .foregroundColor(.red)
            
            Spacer()
            
            Text("Kept: \(keptFiles.count)")
                .foregroundColor(.green)
            
            Spacer()
            
            Button("Finish Review") {
                finishReview()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }
    
    private var completionView: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.green)
            
            Text("All done!")
                .font(.title)
            
            Text("Deleted \(deletedFiles.count) files • Kept \(keptFiles.count) files")
                .foregroundColor(.secondary)
            
            Button("Close") {
                finishReview()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }
    
    // MARK: - Actions
    
    private func deleteCurrentFile() {
        guard let file = currentFile else { return }
        deletedFiles.append(file)
        moveToNext()
    }
    
    private func keepCurrentFile() {
        guard let file = currentFile else { return }
        keptFiles.append(file)
        moveToNext()
    }
    
    private func skipCurrentFile() {
        moveToNext()
    }
    
    private func moveToNext() {
        withAnimation {
            if currentIndex < appState.expiredFiles.count - 1 {
                currentIndex += 1
            }
        }
    }
    
    private func finishReview() {
        // Execute deletions (move to trash)
        for file in deletedFiles {
            try? FileManager.default.trashItem(
                at: URL(fileURLWithPath: file.filePath),
                resultingItemURL: nil
            )
        }
        
        // Execute keeps (move to Kept folder)
        for file in keptFiles {
            appState.moveToKeptFolder(file)
        }
        
        // Close window
        NSApplication.shared.keyWindow?.close()
    }
    
    private func setupKeyboardHandling() {
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            switch event.keyCode {
            case 51: // Backspace
                deleteCurrentFile()
                return nil
            case 36: // Return
                keepCurrentFile()
                return nil
            case 125: // Down arrow
                skipCurrentFile()
                return nil
            case 123: // Left arrow
                deleteCurrentFile()
                return nil
            case 124: // Right arrow
                keepCurrentFile()
                return nil
            default:
                return event
            }
        }
    }
    
    // MARK: - Computed
    
    private var totalDeletedSize: String {
        let total = deletedFiles.reduce(0) { $0 + $1.fileSize }
        return ByteCountFormatter.string(fromByteCount: total, countStyle: .file)
    }
}
```

---

## Implementation Phases

### Phase 1: Foundation (Week 1)
- [ ] Project setup with SwiftUI
- [ ] Menubar app structure (MenuBarExtra)
- [ ] Basic file monitoring (FSEvents for Desktop/Downloads)
- [ ] Simple JSON storage for tracked files
- [ ] File model and expiration logic

### Phase 2: Review Interface (Week 1-2)
- [ ] Review window layout
- [ ] Quick Look preview integration
- [ ] File metadata display
- [ ] Delete/Keep/Skip actions
- [ ] Keyboard shortcuts
- [ ] Thumbnail strip navigation

### Phase 3: File Operations (Week 2)
- [ ] Move to Trash implementation
- [ ] "Keep" folder organization (year/month)
- [ ] File access metadata reading (times opened, last opened)
- [ ] Badge count updates

### Phase 4: Polish (Week 2-3)
- [ ] Settings window
- [ ] Local notifications for weekly reminder
- [ ] Launch at login
- [ ] Sparkle integration for updates
- [ ] App icon and design polish

---

## Distribution Checklist

### Before Release
- [ ] Apple Developer account ($99/year)
- [ ] Code signing certificate
- [ ] Notarization setup
- [ ] DMG creation script
- [ ] Landing page (Framer/Carrd)
- [ ] Payment integration (LemonSqueezy/Paddle)

### Notarization Script

```bash
#!/bin/bash
# notarize.sh

APP_NAME="Tidey"
BUNDLE_ID="com.yourname.tidey"
DEV_ACCOUNT="your@email.com"
TEAM_ID="XXXXXXXXXX"

# Archive
xcodebuild archive \
  -scheme "$APP_NAME" \
  -archivePath "build/$APP_NAME.xcarchive"

# Export
xcodebuild -exportArchive \
  -archivePath "build/$APP_NAME.xcarchive" \
  -exportPath "build/export" \
  -exportOptionsPlist "ExportOptions.plist"

# Create DMG
create-dmg \
  --volname "$APP_NAME" \
  --window-size 500 300 \
  --icon-size 100 \
  --icon "$APP_NAME.app" 125 150 \
  --app-drop-link 375 150 \
  "build/$APP_NAME.dmg" \
  "build/export/$APP_NAME.app"

# Notarize
xcrun notarytool submit "build/$APP_NAME.dmg" \
  --apple-id "$DEV_ACCOUNT" \
  --team-id "$TEAM_ID" \
  --wait

# Staple
xcrun stapler staple "build/$APP_NAME.dmg"
```

---

## Future Features (Post-MVP)

- Smart detection (text in screenshots, code snippets)
- Custom rules per file type
- "Expire faster if never opened" option
- iCloud sync for settings
- Finder extension for badges
- Widget showing pending count
- Bulk actions ("delete all screenshots")
- File grouping (screenshots taken within 5 min)
- "Undo" for recent deletions
- Statistics dashboard

---

## Resources

- [FSEvents Programming Guide](https://developer.apple.com/library/archive/documentation/Darwin/Conceptual/FSEvents_ProgGuide/)
- [MenuBarExtra Documentation](https://developer.apple.com/documentation/swiftui/menubarextra)
- [Quick Look Framework](https://developer.apple.com/documentation/quicklook)
- [Sparkle Framework](https://sparkle-project.org/)
- [create-dmg](https://github.com/create-dmg/create-dmg)
- [LemonSqueezy](https://www.lemonsqueezy.com/)

---

Good luck building! 🚀
