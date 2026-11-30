import SwiftUI

struct AlbumGrid: View {
    let albums: [Album]

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 150, maximum: 230), spacing: 16, alignment: .top)],
            alignment: .leading,
            spacing: 24
        ) {
            ForEach(albums) { album in
                AlbumCard(album: album)
            }
        }
        .padding(.horizontal, Theme.pagePadding)
    }
}

/// Horizontally scrolling row of albums ("More by…", "Appears On").
struct AlbumShelf: View {
    let albums: [Album]
    var cardWidth: CGFloat = 150

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: 14) {
                ForEach(albums) { album in
                    AlbumCard(album: album).frame(width: cardWidth)
                }
            }
            .scrollTargetLayout()
        }
        .contentMargins(.horizontal, Theme.pagePadding, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.never)
    }
}

struct AlbumCard: View {
    let album: Album
    var showsArtist = true

    @Environment(LibraryStore.self) private var library
    @Environment(Player.self) private var player

    var body: some View {
        let isCurrent = player.currentTrackID.map { id in album.tracks.contains { $0.id == id } } ?? false
        NavigationLink(value: Destination.album(album.id)) {
            VStack(alignment: .leading, spacing: 8) {
                ArtworkView(request: album.artwork, pixelSize: 480, cornerRadius: 8)
                    .shadow(color: Theme.shadow(0.25), radius: 6, y: 3)
                    .overlay(alignment: .topLeading) {
                        if isCurrent {
                            EqualizerBars(isAnimating: player.isPlaying, color: .white, height: 11)
                                .padding(7)
                                .background(Circle().fill(Theme.accent))
                                .padding(8)
                        }
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text(album.title)
                        .font(.ui(14.5, .semibold))
                        .foregroundStyle(isCurrent ? Theme.accent : Theme.primaryText)
                        .lineLimit(1)
                    if showsArtist {
                        Text(album.artist)
                            .font(.ui(13.5))
                            .foregroundStyle(Theme.secondaryText)
                            .lineLimit(1)
                    }
                    if let year = album.year {
                        Text(String(year))
                            .font(.ui(12))
                            .foregroundStyle(Theme.tertiaryText)
                    }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .contextMenu {
            AlbumMenuItems(album: album)
        } preview: {
            ArtworkView(request: album.artwork, pixelSize: 600, cornerRadius: 0)
                .frame(width: 280, height: 280)
        }
        .accessibilityElement(children: .combine)
    }
}

struct ArtistGrid: View {
    let artists: [Artist]

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 100, maximum: 170), spacing: 16, alignment: .top)],
            alignment: .leading,
            spacing: 22
        ) {
            ForEach(artists) { artist in
                ArtistCard(artist: artist)
            }
        }
        .padding(.horizontal, Theme.pagePadding)
    }
}

struct ArtistCard: View {
    let artist: Artist

    var body: some View {
        NavigationLink(value: Destination.artist(artist.id)) {
            VStack(spacing: 8) {
                ArtworkView(request: artist.artwork, pixelSize: 360, circular: true, placeholderText: artist.albums.isEmpty ? artist.name : nil)
                    .shadow(color: Theme.shadow(0.25), radius: 6, y: 3)
                VStack(spacing: 2) {
                    Text(artist.name)
                        .font(.ui(14, .semibold))
                        .foregroundStyle(Theme.primaryText)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.ui(12))
                        .foregroundStyle(Theme.secondaryText)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .contextMenu { ArtistMenuItems(artist: artist) }
        .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        if artist.albums.isEmpty { return "Appears on \(Formatters.count(artist.appearsOn.count, "album"))" }
        return Formatters.count(artist.albums.count, "album")
    }
}
