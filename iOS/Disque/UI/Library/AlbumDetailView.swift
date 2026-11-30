import SwiftUI

struct AlbumDetailView: View {
    let albumID: String
    @Environment(LibraryStore.self) private var library

    var body: some View {
        if let album = library.index.albumsByID[albumID] {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    AlbumHeader(album: album)
                    AlbumTrackList(album: album)
                    AlbumFooter(album: album)
                        .padding(.horizontal, Theme.pagePadding)
                        .padding(.top, 18)
                    MoreByArtist(album: album)
                        .padding(.top, 36)
                }
                .padding(.bottom, 32)
                .background(alignment: .top) { HeroBackdrop(request: album.artwork, height: 520) }
            }
            .navigationTitle(album.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        library.toggleFavorite(album)
                    } label: {
                        Label(library.isFavorite(album) ? "Remove from Favorites" : "Add to Favorites",
                              systemImage: library.isFavorite(album) ? "heart.fill" : "heart")
                    }
                    .tint(library.isFavorite(album) ? Theme.accent : nil)
                    MoreMenuButton { AlbumMenuItems(album: album) }
                }
            }
        } else {
            EmptyStateView(systemImage: "square.stack", title: "Album not found", message: "This album is no longer in your library.")
        }
    }
}

private struct AlbumHeader: View {
    let album: Album
    @Environment(LibraryStore.self) private var library
    @Environment(Player.self) private var player

    var body: some View {
        let isCurrent = album.tracks.contains { $0.id == player.currentTrackID }
        VStack(spacing: 0) {
            ArtworkView(request: album.artwork, pixelSize: 900, cornerRadius: 10)
                .frame(maxWidth: 290)
                .shadow(color: Theme.shadow(0.5), radius: 24, y: 12)
                .padding(.horizontal, 44)
                .padding(.top, 12)

            VStack(spacing: 6) {
                Text(album.title)
                    .font(.display(24, .heavy))
                    .foregroundStyle(Theme.primaryText)
                    .multilineTextAlignment(.center)
                if album.isCompilation || library.index.artistsByID[album.artistID] == nil {
                    Text(album.artist)
                        .font(.ui(18, .medium))
                        .foregroundStyle(Theme.secondaryText)
                } else {
                    NavigationLink(value: Destination.artist(album.artistID)) {
                        Text(album.artist)
                            .font(.ui(18, .medium))
                            .foregroundStyle(Theme.accent)
                    }
                    .buttonStyle(PressableStyle())
                }
                Text(meta)
                    .font(.ui(13))
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.top, 2)
            }
            .padding(.horizontal, Theme.pagePadding)
            .padding(.top, 22)

            PlayShuffleButtons(isPlaying: isCurrent && player.isPlaying) {
                if isCurrent { player.togglePlayPause() } else { player.play(album.tracks, source: album.title) }
            } shuffle: {
                player.play(album.tracks, shuffle: true, source: album.title)
            }
            .padding(.horizontal, Theme.pagePadding)
            .padding(.top, 20)
            .padding(.bottom, 16)
        }
        .frame(maxWidth: .infinity)
    }

    private var meta: String {
        var parts: [String] = []
        if album.isCompilation { parts.append("Compilation") }
        if let genre = album.genre { parts.append(genre) }
        if let year = album.year { parts.append(String(year)) }
        parts.append(album.shortQuality)
        return parts.joined(separator: " · ")
    }
}

private struct AlbumTrackList: View {
    let album: Album
    @Environment(Player.self) private var player

    var body: some View {
        let discs = Dictionary(grouping: album.tracks.enumerated(), by: { $0.element.discNumber ?? 1 })
            .sorted { $0.key < $1.key }
        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(discs, id: \.key) { disc, entries in
                if album.discCount > 1 {
                    Label("Disc \(disc)", systemImage: "opticaldisc")
                        .font(.ui(14, .semibold))
                        .foregroundStyle(Theme.secondaryText)
                        .padding(.horizontal, Theme.pagePadding)
                        .padding(.top, disc == discs.first?.key ? 4 : 20)
                        .padding(.bottom, 4)
                }
                ForEach(entries, id: \.element.id) { offset, track in
                    TrackRow(
                        track: track,
                        style: .album(albumArtist: album.artist),
                        number: track.trackNumber ?? (offset + 1)
                    ) {
                        player.play(album.tracks, startAt: offset, source: album.title)
                    }
                    Divider()
                        .padding(.leading, Theme.pagePadding + 40)
                }
            }
        }
    }
}

private struct AlbumFooter: View {
    let album: Album

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(summary)
            Label(FolderNames.display(album.directory), systemImage: "folder")
                .lineLimit(2)
        }
        .font(.ui(13))
        .foregroundStyle(Theme.tertiaryText)
    }

    private var summary: String {
        var parts: [String] = []
        if let year = album.year { parts.append("Released \(year)") }
        parts.append(Formatters.count(album.tracks.count, "track"))
        if album.discCount > 1 { parts.append(Formatters.count(album.discCount, "disc")) }
        parts.append(Formatters.longDuration(album.duration))
        parts.append(Formatters.fileSize(album.totalSize))
        return parts.joined(separator: " · ")
    }
}

private struct MoreByArtist: View {
    let album: Album
    @Environment(LibraryStore.self) private var library
    @Environment(AppRouter.self) private var router

    var body: some View {
        if !album.isCompilation, let artist = library.index.artistsByID[album.artistID] {
            let others = (artist.albums + artist.appearsOn).filter { $0.id != album.id }
            if !others.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    SectionTitle(title: "More by \(artist.name)", action: ("See All", { router.showArtist(artist.id) }))
                        .padding(.horizontal, Theme.pagePadding)
                    AlbumShelf(albums: others)
                }
            }
        }
    }
}
