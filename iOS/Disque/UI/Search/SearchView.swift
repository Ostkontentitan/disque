import SwiftUI

/// The Search tab: genres to browse, and results as you type.
struct SearchView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        Group {
            if router.searchText.trimmed.isEmpty {
                BrowseView()
            } else {
                SearchResultsView(query: router.searchText)
            }
        }
        .navigationTitle("Search")
        // Always under the title: with the mini player in the tab bar, the search tab doesn't turn into a search field.
        .searchable(text: $router.searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Artists, albums and tracks")
    }
}

private struct BrowseView: View {
    @Environment(LibraryStore.self) private var library

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                let recent = Array(AlbumSort.recentlyAdded.apply(library.index.albums).prefix(12))
                if !recent.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        SectionTitle(title: "Recently Added")
                            .padding(.horizontal, Theme.pagePadding)
                        AlbumShelf(albums: recent)
                    }
                }
                if !library.index.genres.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        SectionTitle(title: "Browse by Genre")
                            .padding(.horizontal, Theme.pagePadding)
                        GenreGrid(genres: library.index.genres)
                    }
                }
            }
            .padding(.vertical, 16)
        }
    }
}

private struct SearchResultsView: View {
    let query: String
    @Environment(LibraryStore.self) private var library
    @Environment(Player.self) private var player
    @State private var results = SearchResults()
    @State private var hasSearched = false

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 30) {
                if hasSearched && results.isEmpty {
                    EmptyStateView(
                        systemImage: "magnifyingglass",
                        title: "No results",
                        message: "Nothing in your library matches “\(query.trimmed)”. Try another spelling or fewer words."
                    )
                    .padding(.top, 40)
                }

                if !results.artists.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        SectionTitle(title: "Artists", subtitle: "\(results.artists.count)")
                            .padding(.horizontal, Theme.pagePadding)
                        ScrollView(.horizontal) {
                            LazyHStack(alignment: .top, spacing: 16) {
                                ForEach(results.artists.prefix(20)) { artist in
                                    ArtistCard(artist: artist).frame(width: 110)
                                }
                            }
                        }
                        .contentMargins(.horizontal, Theme.pagePadding, for: .scrollContent)
                        .scrollIndicators(.never)
                    }
                }

                if !results.albums.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        SectionTitle(title: "Albums", subtitle: "\(results.albums.count)")
                            .padding(.horizontal, Theme.pagePadding)
                        AlbumShelf(albums: Array(results.albums.prefix(30)))
                    }
                }

                if !results.tracks.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        SectionTitle(title: "Tracks", subtitle: "\(results.tracks.count)")
                            .padding(.horizontal, Theme.pagePadding)
                        let tracks = Array(results.tracks.prefix(100))
                        ForEach(Array(tracks.enumerated()), id: \.element.id) { offset, track in
                            TrackRow(track: track, style: .list) {
                                player.play(tracks, startAt: offset, source: "Search")
                            }
                        }
                    }
                }
            }
            .padding(.vertical, 16)
        }
        .scrollDismissesKeyboard(.immediately)
        .task(id: "\(query)#\(library.index.revision)") {
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled else { return }
            let index = library.index
            let text = query
            let computed = await Task.detached(priority: .userInitiated) {
                SearchResults.compute(query: text, in: index)
            }.value
            guard !Task.isCancelled else { return }
            results = computed
            hasSearched = true
        }
    }
}
