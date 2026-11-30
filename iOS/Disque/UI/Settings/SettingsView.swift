import SwiftUI

struct SettingsView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Typeface.storageKey) private var typeface: Typeface = .system
    @State private var isPickingFolder = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(library.folders, id: \.self) { folder in
                        FolderRow(path: folder)
                            .deleteDisabled(!library.canRemoveFolder(folder))
                    }
                    .onDelete { offsets in
                        for folder in offsets.map({ library.folders[$0] }) {
                            library.removeFolder(folder)
                        }
                    }
                    Button {
                        isPickingFolder = true
                    } label: {
                        Label("Add Folder…", systemImage: "folder.badge.plus")
                    }
                } header: {
                    Text("Music Folders")
                } footer: {
                    Text("Music you copy into \(FolderNames.appFolder) is always included. Removing a folder only removes it from Disque; your files stay where they are. Disque checks for changes when you open it, or pull down in Library.")
                }

                Section("Library") {
                    LabeledContent("Tracks", value: library.index.tracks.count.formatted())
                    LabeledContent("Albums", value: library.index.albums.count.formatted())
                    LabeledContent("Artists", value: library.index.artists.count.formatted())
                    LabeledContent("Total Playing Time", value: Formatters.longDuration(library.index.totalDuration))
                    if library.isScanning {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text(library.scanTotal > 0 ? "Reading \(library.scanCompleted) of \(library.scanTotal) files…" : "Checking for changes…")
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Button("Check for Changes") { library.rescan() }
                        Button("Rebuild Library") {
                            ArtworkLoader.shared.clearFolderCache()
                            library.rebuildFromScratch()
                        }
                    }
                }

                Section("Font") {
                    ForEach(Typeface.allCases) { face in
                        Button {
                            typeface = face
                        } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(face.title)
                                        .font(face.display(17, .semibold))
                                        .foregroundStyle(Theme.primaryText)
                                    Text(face.summary)
                                        .font(face.text(13, .regular))
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if typeface == face {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(Theme.accent)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(typeface == face ? .isSelected : [])
                    }
                }

                Section {
                    VStack(spacing: 8) {
                        Wordmark(size: 22)
                        Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–")")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .confirm) { dismiss() }
                }
            }
            .musicFolderPicker(isPresented: $isPickingFolder)
        }
    }
}

private struct FolderRow: View {
    let path: String
    @Environment(LibraryStore.self) private var library

    var body: some View {
        let isAppFolder = !library.canRemoveFolder(path)
        let isReachable = LibraryScanner.isReachableDirectory(path)
        HStack(spacing: 12) {
            Image(systemName: isAppFolder ? "iphone" : (isReachable ? "folder.fill" : "externaldrive.badge.exclamationmark"))
                .font(.system(size: 17))
                .foregroundStyle(isReachable ? Theme.accent : Theme.tertiaryText)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(FolderNames.name(path))
                Text(isReachable ? FolderNames.display(path) : "Not available right now")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
    }
}
