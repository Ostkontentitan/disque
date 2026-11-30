import SwiftUI

struct GenreGrid: View {
    let genres: [Genre]

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 160, maximum: 340), spacing: 14, alignment: .top)],
            alignment: .leading,
            spacing: 14
        ) {
            ForEach(genres) { genre in
                GenreTile(genre: genre)
            }
        }
        .padding(.horizontal, Theme.pagePadding)
    }
}

struct GenreTile: View {
    let genre: Genre

    var body: some View {
        let color = Theme.tileColor(seed: genre.name)
        NavigationLink(value: Destination.genre(genre.id)) {
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(LinearGradient(colors: [color, color.opacity(0.55)], startPoint: .topLeading, endPoint: .bottomTrailing))

                // Fanned covers peeking out at the top right.
                ZStack {
                    ForEach(Array(genre.albums.prefix(3).enumerated().reversed()), id: \.offset) { offset, album in
                        ArtworkView(request: album.artwork, pixelSize: 160, cornerRadius: 4)
                            .frame(width: 52, height: 52)
                            .shadow(color: .black.opacity(0.35), radius: 5, y: 3)
                            .rotationEffect(.degrees(Double(offset - 1) * 10))
                            .offset(x: CGFloat(offset) * 18 - 18, y: CGFloat(abs(offset - 1)) * 3)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(.trailing, 28)
                .padding(.top, 12)

                VStack(alignment: .leading, spacing: 2) {
                    Text(genre.name)
                        .font(.display(17, .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(Formatters.count(genre.albums.count, "album"))
                        .font(.ui(12, .medium))
                        .foregroundStyle(.white.opacity(0.75))
                }
                .padding(14)
            }
            .frame(height: 112)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .combine)
    }
}

struct GenreDetailView: View {
    let genreID: String
    @Environment(LibraryStore.self) private var library
    @Environment(Player.self) private var player
    @AppStorage("genre.sort") private var sort: AlbumSort = .artist

    var body: some View {
        if let genre = library.index.genresByID[genreID] {
            let tracks = genre.albums.flatMap(\.tracks)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 8) {
                        Kicker(text: "GENRE")
                        Text(genre.name)
                            .font(.display(32, .heavy))
                            .foregroundStyle(Theme.primaryText)
                        Text("\(Formatters.count(genre.albums.count, "album")) · \(Formatters.count(tracks.count, "track")) · \(Formatters.longDuration(tracks.reduce(0) { $0 + $1.duration }))")
                            .font(.ui(13))
                            .foregroundStyle(Theme.secondaryText)
                        PlayShuffleButtons {
                            player.play(tracks, shuffle: false, source: genre.name)
                        } shuffle: {
                            player.play(tracks, shuffle: true, source: genre.name)
                        }
                        .padding(.top, 14)
                    }
                    .padding(.horizontal, Theme.pagePadding)
                    .padding(.top, 8)
                    .padding(.bottom, 26)

                    AlbumGrid(albums: sort.apply(genre.albums))
                }
                .padding(.bottom, 32)
                .background(alignment: .top) {
                    LinearGradient(colors: [Theme.tileColor(seed: genre.name).opacity(0.45), Theme.background], startPoint: .top, endPoint: .bottom)
                        .frame(height: 360)
                        .padding(.top, -120)
                        .allowsHitTesting(false)
                }
            }
            .navigationTitle(genre.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    AlbumSortMenu(sort: $sort)
                }
            }
        } else {
            EmptyStateView(systemImage: "guitars", title: "Genre not found", message: "No albums in your library use this genre anymore.")
        }
    }
}

struct AlbumSortMenu: View {
    @Binding var sort: AlbumSort

    var body: some View {
        Menu {
            Picker("Sort By", selection: $sort) {
                ForEach(AlbumSort.allCases) { Text($0.title).tag($0) }
            }
        } label: {
            Label("Sort", systemImage: "arrow.up.arrow.down")
        }
    }
}
