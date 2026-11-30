import SwiftUI

struct FavoritesView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(Player.self) private var player
    @AppStorage("favorites.section") private var section: FavoritesSection = .albums

    var body: some View {
        PinnedHeaderScroll(resetID: section) {
            TabStrip(tabs: FavoritesSection.allCases, title: \.title, selection: $section)
        } content: {
            switch section {
            case .albums:
                let albums = library.favoriteAlbumList
                if albums.isEmpty {
                    emptyState("No favorite albums yet", "Tap the heart on an album's page to keep it here.")
                } else {
                    AlbumGrid(albums: albums).padding(.vertical, 16)
                }
            case .tracks:
                let tracks = library.favoriteTrackList
                if tracks.isEmpty {
                    emptyState("No favorite tracks yet", "Touch and hold a track, then choose Add to Favorites.")
                } else {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(tracks.enumerated()), id: \.element.id) { offset, track in
                            TrackRow(track: track, style: .list) {
                                player.play(tracks, startAt: offset, source: "Favorites")
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
            case .artists:
                let artists = library.favoriteArtistList
                if artists.isEmpty {
                    emptyState("No favorite artists yet", "Tap the heart on an artist's page to follow them here.")
                } else {
                    ArtistGrid(artists: artists).padding(.vertical, 16)
                }
            }
        }
        .navigationTitle("Favorites")
        .toolbar {
            if section == .tracks, !library.favoriteTrackList.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        player.play(library.favoriteTrackList, shuffle: true, source: "Favorites")
                    } label: {
                        Label("Shuffle", systemImage: "shuffle")
                    }
                }
            }
        }
    }

    private func emptyState(_ title: String, _ message: String) -> some View {
        EmptyStateView(systemImage: "heart", title: title, message: message)
            .padding(.top, 60)
    }
}

struct RecentlyPlayedView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(Player.self) private var player
    @State private var isConfirmingClear = false

    var body: some View {
        let entries = library.history.compactMap { entry in library.index.tracksByID[entry.path].map { (entry, $0) } }
        let tracks = entries.map(\.1)
        Group {
            if entries.isEmpty {
                ScrollView {
                    EmptyStateView(systemImage: "clock.arrow.circlepath", title: "Nothing played yet", message: "Tracks you play will show up here.")
                        .padding(.top, 60)
                }
            } else {
                List {
                    ForEach(Array(entries.enumerated()), id: \.element.0.id) { offset, item in
                        TrackRow(track: item.1, style: .list, detail: Formatters.relativeDate(item.0.date)) {
                            player.play(tracks, startAt: offset, source: "Recently Played")
                        }
                        .plainListRow()
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("Recently Played")
        .toolbar {
            if !entries.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Clear") { isConfirmingClear = true }
                        .confirmationDialog("Clear the list of recently played tracks?", isPresented: $isConfirmingClear, titleVisibility: .visible) {
                            Button("Clear History", role: .destructive) { library.clearHistory() }
                        }
                }
            }
        }
    }
}
