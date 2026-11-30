import SwiftUI

/// The Library tab: Albums · Artists · Tracks · Genres.
struct LibraryView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(Player.self) private var player
    @Environment(AppRouter.self) private var router
    @AppStorage("library.section") private var section: LibrarySection = .albums
    @AppStorage("albums.sort") private var albumSort: AlbumSort = .recentlyAdded
    @AppStorage("albums.genre") private var genreFilter = ""
    @AppStorage("tracks.sortKey") private var trackSort: TrackSortKey = .artist
    @AppStorage("tracks.ascending") private var trackAscending = true

    private var isEmpty: Bool { library.index.tracks.isEmpty }

    var body: some View {
        Group {
            if !library.hasLoaded {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if isEmpty {
                ScrollView { LibraryOnboarding() }
            } else {
                PinnedHeaderScroll(resetID: section) {
                    VStack(alignment: .leading, spacing: 0) {
                        TabStrip(tabs: LibrarySection.allCases, title: \.title, selection: $section)
                        ScanStatus()
                    }
                    .animation(.default, value: library.isScanning)
                } content: {
                    switch section {
                    case .albums: AlbumsSection(sort: albumSort, genreFilter: genreFilter)
                    case .artists: ArtistGrid(artists: library.index.artists).padding(.vertical, 16)
                    case .tracks: TracksSection(sortKey: trackSort, ascending: trackAscending)
                    case .genres: GenresSection()
                    }
                }
            }
        }
        .refreshable { await library.refresh() }
        .navigationTitle("Library")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    router.isSettingsPresented = true
                } label: {
                    Label("Settings", systemImage: "gearshape")
                }
            }
            if !isEmpty {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    sectionMenu
                    Button {
                        player.play(library.index.tracks, shuffle: true, source: "Library")
                    } label: {
                        Label("Shuffle All", systemImage: "shuffle")
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var sectionMenu: some View {
        switch section {
        case .albums:
            Menu {
                Picker("Sort By", selection: $albumSort) {
                    ForEach(AlbumSort.allCases) { Text($0.title).tag($0) }
                }
                if !library.index.genres.isEmpty {
                    Picker("Genre", selection: $genreFilter) {
                        Text("All Genres").tag("")
                        ForEach(library.index.genres) { Text($0.name).tag($0.id) }
                    }
                    .pickerStyle(.menu)
                }
            } label: {
                Label("Sort and Filter", systemImage: genreFilter.isEmpty ? "line.3.horizontal.decrease" : "line.3.horizontal.decrease.circle.fill")
            }
        case .tracks:
            Menu {
                Picker("Sort By", selection: $trackSort) {
                    ForEach(TrackSortKey.allCases) { Text($0.title).tag($0) }
                }
                Picker("Order", selection: $trackAscending) {
                    Text("Ascending").tag(true)
                    Text("Descending").tag(false)
                }
            } label: {
                Label("Sort", systemImage: "arrow.up.arrow.down")
            }
        case .artists, .genres:
            EmptyView()
        }
    }
}

// MARK: - Sections

private struct AlbumsSection: View {
    let sort: AlbumSort
    let genreFilter: String
    @Environment(LibraryStore.self) private var library

    var body: some View {
        let filtered = genreFilter.isEmpty
            ? library.index.albums
            : library.index.albums.filter { $0.genre?.searchKey == genreFilter }
        if filtered.isEmpty {
            EmptyStateView(systemImage: "square.stack", title: "No albums", message: "No albums match this filter.")
                .padding(.top, 40)
        } else {
            AlbumGrid(albums: sort.apply(filtered))
                .padding(.vertical, 16)
        }
    }
}

private struct GenresSection: View {
    @Environment(LibraryStore.self) private var library

    var body: some View {
        if library.index.genres.isEmpty {
            EmptyStateView(systemImage: "guitars", title: "No genres", message: "Your files don't have genre tags yet.")
                .padding(.top, 40)
        } else {
            GenreGrid(genres: library.index.genres)
                .padding(.vertical, 16)
        }
    }
}

private struct TracksSection: View {
    let sortKey: TrackSortKey
    let ascending: Bool
    @Environment(LibraryStore.self) private var library
    @Environment(Player.self) private var player
    @State private var sorted: [Track] = []

    private struct SortToken: Equatable {
        let revision: Int
        let key: TrackSortKey
        let ascending: Bool
    }

    var body: some View {
        LazyVStack(spacing: 0) {
            ForEach(Array(sorted.enumerated()), id: \.element.id) { offset, track in
                TrackRow(track: track, style: .list) {
                    player.play(sorted, startAt: offset, source: "Library")
                }
            }
        }
        .padding(.vertical, 8)
        .task(id: SortToken(revision: library.index.revision, key: sortKey, ascending: ascending)) {
            let tracks = library.index.tracks
            if sortKey == .artist && ascending {
                sorted = tracks
                return
            }
            let key = sortKey
            let order = ascending
            let result = await Task.detached(priority: .userInitiated) {
                TrackSortKey.sort(tracks, by: key, ascending: order)
            }.value
            if !Task.isCancelled { sorted = result }
        }
    }
}

// MARK: - First run

/// Shown while the library has no music yet: explains the two ways to get music onto the device.
struct LibraryOnboarding: View {
    @Environment(LibraryStore.self) private var library
    @State private var isPickingFolder = false

    var body: some View {
        VStack(spacing: 20) {
            VinylMark(size: 96)
                .shadow(color: Theme.accent.opacity(0.35), radius: 36)
                .padding(.top, 36)
                .padding(.bottom, 4)
            Text("Your music, beautifully organised")
                .font(.display(26, .heavy))
                .foregroundStyle(Theme.primaryText)
                .multilineTextAlignment(.center)
            if library.isScanning {
                ProgressView()
                Text(library.scanTotal > 0 ? "Reading \(library.scanCompleted) of \(library.scanTotal) files…" : "Looking for music…")
                    .font(.ui(14))
                    .foregroundStyle(Theme.secondaryText)
            } else {
                Text("Disque plays the music files you keep on this device or in iCloud Drive. It reads their tags and artwork and groups them into albums and artists.")
                    .font(.ui(15))
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)

                VStack(alignment: .leading, spacing: 18) {
                    OnboardingStep(
                        systemImage: "folder.badge.plus",
                        title: "Add a folder",
                        message: "Choose a folder of music in iCloud Drive, on this \(UIDevice.current.model) or on a connected drive."
                    )
                    OnboardingStep(
                        systemImage: "square.and.arrow.down.on.square",
                        title: "Or copy music to Disque",
                        message: "Put files in \(FolderNames.appFolder) with the Files app, or drag them onto Disque in Finder's Files tab when your \(UIDevice.current.model) is connected to a Mac."
                    )
                }
                .padding(.vertical, 6)

                Button {
                    isPickingFolder = true
                } label: {
                    Label("Choose a Folder…", systemImage: "folder.badge.plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PillButtonStyle())
                Text("Formats: MP3, AAC/M4A, FLAC, WAV and AIFF.")
                    .font(.ui(12))
                    .foregroundStyle(Theme.tertiaryText)
            }
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 32)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity)
        .musicFolderPicker(isPresented: $isPickingFolder)
    }
}

private struct OnboardingStep: View {
    let systemImage: String
    let title: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: systemImage)
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(Theme.accent)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.ui(15, .semibold))
                    .foregroundStyle(Theme.primaryText)
                Text(message)
                    .font(.ui(14))
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

extension View {
    /// Presents the Files picker for choosing music folders and adds the picked folders to the library.
    func musicFolderPicker(isPresented: Binding<Bool>) -> some View {
        modifier(MusicFolderPicker(isPresented: isPresented))
    }
}

private struct MusicFolderPicker: ViewModifier {
    @Binding var isPresented: Bool
    @Environment(LibraryStore.self) private var library

    func body(content: Content) -> some View {
        content.fileImporter(isPresented: $isPresented, allowedContentTypes: [.folder], allowsMultipleSelection: true) { result in
            if case .success(let urls) = result {
                library.addFolders(urls)
            }
        }
    }
}
