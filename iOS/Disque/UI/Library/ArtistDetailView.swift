import SwiftUI

struct ArtistDetailView: View {
    let artistID: String
    @Environment(LibraryStore.self) private var library
    @Environment(Player.self) private var player
    @State private var showsAllTracks = false

    private static let collapsedTrackCount = 5

    var body: some View {
        if let artist = library.index.artistsByID[artistID] {
            ScrollView {
                VStack(alignment: .leading, spacing: 34) {
                    header(artist)

                    if !artist.tracks.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            SectionTitle(
                                title: "Tracks",
                                subtitle: "\(artist.tracks.count)",
                                action: artist.tracks.count > Self.collapsedTrackCount
                                    ? (showsAllTracks ? "Show Less" : "Show All", { withAnimation { showsAllTracks.toggle() } })
                                    : nil
                            )
                            .padding(.horizontal, Theme.pagePadding)
                            let shown = Array(artist.tracks.prefix(showsAllTracks ? artist.tracks.count : Self.collapsedTrackCount))
                            LazyVStack(spacing: 0) {
                                ForEach(Array(shown.enumerated()), id: \.element.id) { offset, track in
                                    TrackRow(track: track, style: .artist) {
                                        player.play(artist.tracks, startAt: offset, source: artist.name)
                                    }
                                }
                            }
                        }
                    }

                    if !artist.albums.isEmpty {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionTitle(title: "Albums", subtitle: "\(artist.albums.count)")
                                .padding(.horizontal, Theme.pagePadding)
                            AlbumGrid(albums: artist.albums)
                        }
                    }

                    if !artist.appearsOn.isEmpty {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionTitle(title: "Appears On", subtitle: "\(artist.appearsOn.count)")
                                .padding(.horizontal, Theme.pagePadding)
                            AlbumShelf(albums: artist.appearsOn)
                        }
                    }
                }
                .padding(.bottom, 32)
                .background(alignment: .top) { HeroBackdrop(request: artist.artwork, height: 480) }
            }
            .navigationTitle(artist.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        library.toggleFavorite(artist)
                    } label: {
                        Label(library.isFavorite(artist) ? "Remove from Favorites" : "Add to Favorites",
                              systemImage: library.isFavorite(artist) ? "heart.fill" : "heart")
                    }
                    .tint(library.isFavorite(artist) ? Theme.accent : nil)
                    MoreMenuButton { ArtistMenuItems(artist: artist) }
                }
            }
        } else {
            EmptyStateView(systemImage: "music.mic", title: "Artist not found", message: "This artist is no longer in your library.")
        }
    }

    private func header(_ artist: Artist) -> some View {
        VStack(spacing: 0) {
            ArtworkView(request: artist.artwork, pixelSize: 600, circular: true, placeholderText: artist.albums.isEmpty ? artist.name : nil)
                .frame(width: 190, height: 190)
                .shadow(color: Theme.shadow(0.5), radius: 22, y: 10)
                .padding(.top, 12)
            Text(artist.name)
                .font(.display(28, .heavy))
                .foregroundStyle(Theme.primaryText)
                .multilineTextAlignment(.center)
                .padding(.top, 20)
                .padding(.horizontal, Theme.pagePadding)
            Text(stats(artist))
                .font(.ui(13))
                .foregroundStyle(Theme.secondaryText)
                .padding(.top, 6)
            PlayShuffleButtons {
                player.play(artist.tracks, shuffle: false, source: artist.name)
            } shuffle: {
                player.play(artist.tracks, shuffle: true, source: artist.name)
            }
            .padding(.horizontal, Theme.pagePadding)
            .padding(.top, 20)
        }
        .frame(maxWidth: .infinity)
    }

    private func stats(_ artist: Artist) -> String {
        var parts: [String] = []
        if !artist.albums.isEmpty { parts.append(Formatters.count(artist.albums.count, "album")) }
        parts.append(Formatters.count(artist.tracks.count, "track"))
        parts.append(Formatters.longDuration(artist.tracks.reduce(0) { $0 + $1.duration }))
        return parts.joined(separator: " · ")
    }
}
