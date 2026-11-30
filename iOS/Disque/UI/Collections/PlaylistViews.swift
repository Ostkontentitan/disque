import SwiftUI

struct PlaylistsView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(AppRouter.self) private var router

    var body: some View {
        Group {
            if library.playlists.isEmpty {
                ScrollView {
                    EmptyStateView(
                        systemImage: "music.note.list",
                        title: "No playlists yet",
                        message: "Make playlists to collect tracks from across your library."
                    ) {
                        Button {
                            router.requestNewPlaylist(opensPlaylist: true)
                        } label: {
                            Label("New Playlist", systemImage: "plus")
                        }
                        .buttonStyle(PillButtonStyle())
                    }
                    .padding(.top, 60)
                }
            } else {
                List {
                    ForEach(library.playlists) { playlist in
                        NavigationLink(value: Destination.playlist(playlist.id)) {
                            PlaylistRow(playlist: playlist)
                        }
                        .listRowBackground(Color.clear)
                        .contextMenu {
                            Button {
                                router.renamePlaylist = playlist
                            } label: {
                                Label("Rename…", systemImage: "pencil")
                            }
                            Button(role: .destructive) {
                                router.deletePlaylist = playlist
                            } label: {
                                Label("Delete…", systemImage: "trash")
                            }
                        }
                        .swipeActions {
                            Button {
                                router.deletePlaylist = playlist
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                            .tint(.red)
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("Playlists")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    router.requestNewPlaylist(opensPlaylist: true)
                } label: {
                    Label("New Playlist", systemImage: "plus")
                }
            }
        }
    }
}

private struct PlaylistRow: View {
    let playlist: Playlist
    @Environment(LibraryStore.self) private var library

    var body: some View {
        let tracks = library.tracks(in: playlist)
        HStack(spacing: 14) {
            MosaicArtwork(requests: PlaylistArtwork.covers(for: tracks, in: library.index), cornerRadius: 6, seed: playlist.name)
                .frame(width: 60, height: 60)
            VStack(alignment: .leading, spacing: 2) {
                Text(playlist.name)
                    .font(.ui(16, .semibold))
                    .foregroundStyle(Theme.primaryText)
                    .lineLimit(1)
                Text(Formatters.count(tracks.count, "track"))
                    .font(.ui(13.5))
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .padding(.vertical, 4)
    }
}

enum PlaylistArtwork {
    /// Up to four different covers for a playlist mosaic.
    static func covers(for tracks: [Track], in index: LibraryIndex) -> [ArtworkRequest] {
        var seen = Set<String>()
        var result: [ArtworkRequest] = []
        for track in tracks {
            let request = index.artwork(for: track)
            if seen.insert(request.key).inserted { result.append(request) }
            if result.count == 4 { break }
        }
        return result
    }
}

struct PlaylistDetailView: View {
    let playlistID: UUID
    @Environment(LibraryStore.self) private var library
    @Environment(Player.self) private var player
    @Environment(AppRouter.self) private var router
    @State private var editMode: EditMode = .inactive

    var body: some View {
        if let playlist = library.playlist(playlistID) {
            // Tracks whose files are gone stay in the playlist but aren't shown; `offset` is the position in the playlist.
            let entries: [(offset: Int, track: Track)] = playlist.trackPaths.enumerated().compactMap { offset, path in
                library.index.tracksByID[path].map { (offset, $0) }
            }
            let tracks = entries.map(\.track)
            let covers = PlaylistArtwork.covers(for: tracks, in: library.index)
            List {
                header(playlist, tracks: tracks, covers: covers)
                    .plainListRow()
                if entries.isEmpty {
                    EmptyStateView(
                        systemImage: "music.note.list",
                        title: "This playlist is empty",
                        message: "Touch and hold any track or album and choose Add to Playlist to fill it."
                    )
                    .plainListRow()
                }
                ForEach(Array(entries.enumerated()), id: \.offset) { position, entry in
                    TrackRow(
                        track: entry.track,
                        style: .list,
                        onRemoveFromPlaylist: { library.removeTrack(at: entry.offset, fromPlaylist: playlist.id) }
                    ) {
                        player.play(tracks, startAt: position, source: playlist.name)
                    }
                    .plainListRow()
                }
                .onMove { source, destination in
                    let original = IndexSet(source.map { entries[$0].offset })
                    let target = destination < entries.count ? entries[destination].offset : playlist.trackPaths.count
                    library.moveTracks(inPlaylist: playlist.id, from: original, to: target)
                }
                .onDelete { positions in
                    for offset in positions.map({ entries[$0].offset }).sorted(by: >) {
                        library.removeTrack(at: offset, fromPlaylist: playlist.id)
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(alignment: .top) {
                HeroBackdrop(request: covers.first, height: 520)
                    .ignoresSafeArea()
            }
            .environment(\.editMode, $editMode)
            .navigationTitle(playlist.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if !entries.isEmpty {
                        Button(editMode.isEditing ? "Done" : "Edit") {
                            withAnimation { editMode = editMode.isEditing ? .inactive : .active }
                        }
                    }
                    MoreMenuButton {
                        Button {
                            router.renamePlaylist = playlist
                        } label: {
                            Label("Rename…", systemImage: "pencil")
                        }
                        Button {
                            player.addToQueue(tracks)
                        } label: {
                            Label("Add to Queue", systemImage: "text.line.last.and.arrowtriangle.forward")
                        }
                        .disabled(tracks.isEmpty)
                        Divider()
                        Button(role: .destructive) {
                            router.deletePlaylist = playlist
                        } label: {
                            Label("Delete Playlist…", systemImage: "trash")
                        }
                    }
                }
            }
        } else {
            EmptyStateView(systemImage: "music.note.list", title: "Playlist not found", message: "This playlist was deleted.")
        }
    }

    private func header(_ playlist: Playlist, tracks: [Track], covers: [ArtworkRequest]) -> some View {
        VStack(spacing: 0) {
            MosaicArtwork(requests: covers, cornerRadius: 10, seed: playlist.name)
                .frame(width: 220, height: 220)
                .shadow(color: Theme.shadow(0.5), radius: 22, y: 10)
                .padding(.top, 12)
            Text(playlist.name)
                .font(.display(26, .heavy))
                .foregroundStyle(Theme.primaryText)
                .multilineTextAlignment(.center)
                .padding(.top, 20)
            Text("\(Formatters.count(tracks.count, "track")) · \(Formatters.longDuration(tracks.reduce(0) { $0 + $1.duration })) · Updated \(Formatters.relativeDate(playlist.modified).lowercased())")
                .font(.ui(13))
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.top, 6)
            PlayShuffleButtons(isEnabled: !tracks.isEmpty) {
                player.play(tracks, shuffle: false, source: playlist.name)
            } shuffle: {
                player.play(tracks, shuffle: true, source: playlist.name)
            }
            .padding(.top, 20)
            .padding(.bottom, 12)
        }
        .padding(.horizontal, Theme.pagePadding)
        .frame(maxWidth: .infinity)
    }
}
