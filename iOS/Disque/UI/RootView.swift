import SwiftUI

struct RootView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(Player.self) private var player
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AppStorage(Typeface.storageKey) private var typeface: Typeface = .system
    @Namespace private var namespace

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.tab) {
            Tab("Library", systemImage: "square.stack.fill", value: AppTab.library) {
                TabNavigation(tab: .library) { LibraryView() }
            }
            Tab("Favorites", systemImage: "heart.fill", value: AppTab.favorites) {
                TabNavigation(tab: .favorites) { FavoritesView() }
            }
            Tab("Recent", systemImage: "clock.arrow.circlepath", value: AppTab.recent) {
                TabNavigation(tab: .recent) { RecentlyPlayedView() }
            }
            Tab("Playlists", systemImage: "music.note.list", value: AppTab.playlists) {
                TabNavigation(tab: .playlists) { PlaylistsView() }
            }
            Tab(value: AppTab.search, role: .search) {
                TabNavigation(tab: .search) { SearchView() }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tabBarMinimizeBehavior(.onScrollDown)
        .tabViewBottomAccessory(isEnabled: player.hasQueue) {
            MiniPlayer()
                .matchedTransitionSource(id: "now-playing", in: namespace)
        }
        // Presented screens get the app's objects explicitly: they don't always inherit them.
        .fullScreenCover(isPresented: $router.isNowPlayingPresented) {
            NowPlayingView()
                .environment(library)
                .environment(player)
                .environment(router)
                .navigationTransition(.zoom(sourceID: "now-playing", in: namespace))
        }
        .sheet(isPresented: $router.isSettingsPresented) {
            SettingsView()
                .environment(library)
                .environment(player)
                .environment(router)
        }
        .modifier(PlaylistDialogs())
        .tint(Theme.accent)
        // Fonts are resolved when views are built, so rebuild everything when the font or text size changes.
        .id(FontKey(typeface: typeface, size: dynamicTypeSize))
        .task {
            player.library = library
            await library.start()
            player.restoreState(from: library)
        }
    }

    private struct FontKey: Hashable {
        let typeface: Typeface
        let size: DynamicTypeSize
    }
}

/// A tab's navigation stack, kept in the router so other screens can push onto it.
private struct TabNavigation<Content: View>: View {
    let tab: AppTab
    @ViewBuilder var content: Content
    @Environment(AppRouter.self) private var router

    var body: some View {
        NavigationStack(path: Binding(get: { router.path(for: tab) }, set: { router.setPath($0, for: tab) })) {
            content
                .navigationDestination(for: Destination.self) { destination in
                    switch destination {
                    case .album(let id): AlbumDetailView(albumID: id)
                    case .artist(let id): ArtistDetailView(artistID: id)
                    case .genre(let id): GenreDetailView(genreID: id)
                    case .playlist(let id): PlaylistDetailView(playlistID: id)
                    }
                }
        }
    }
}

/// Alerts for creating, renaming and deleting playlists.
private struct PlaylistDialogs: ViewModifier {
    @Environment(LibraryStore.self) private var library
    @Environment(AppRouter.self) private var router
    @State private var name = ""

    func body(content: Content) -> some View {
        content
            .alert("New Playlist", isPresented: Binding(
                get: { router.newPlaylistRequest != nil },
                set: { if !$0 { router.newPlaylistRequest = nil } }
            )) {
                TextField("Playlist name", text: $name)
                Button("Create") {
                    let request = router.newPlaylistRequest
                    let playlist = library.createPlaylist(name: name, tracks: request?.tracks ?? [])
                    router.newPlaylistRequest = nil
                    if request?.opensPlaylist == true {
                        router.tab = .playlists
                        router.show(.playlist(playlist.id))
                    }
                }
                Button("Cancel", role: .cancel) { router.newPlaylistRequest = nil }
            } message: {
                if let count = router.newPlaylistRequest?.tracks.count, count > 0 {
                    Text("The playlist will start with \(Formatters.count(count, "track")).")
                }
            }
            .alert("Rename Playlist", isPresented: Binding(
                get: { router.renamePlaylist != nil },
                set: { if !$0 { router.renamePlaylist = nil } }
            )) {
                TextField("Playlist name", text: $name)
                Button("Rename") {
                    if let playlist = router.renamePlaylist { library.renamePlaylist(playlist.id, to: name) }
                    router.renamePlaylist = nil
                }
                Button("Cancel", role: .cancel) { router.renamePlaylist = nil }
            }
            .confirmationDialog(
                "Delete “\(router.deletePlaylist?.name ?? "")”?",
                isPresented: Binding(
                    get: { router.deletePlaylist != nil },
                    set: { if !$0 { router.deletePlaylist = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Delete Playlist", role: .destructive) {
                    if let playlist = router.deletePlaylist {
                        router.playlistDeleted(playlist.id)
                        library.deletePlaylist(playlist.id)
                    }
                    router.deletePlaylist = nil
                }
            } message: {
                Text("The music files themselves are not affected.")
            }
            .onChange(of: router.newPlaylistRequest?.id) { _, value in
                if value != nil { name = "" }
            }
            .onChange(of: router.renamePlaylist?.id) { _, _ in
                name = router.renamePlaylist?.name ?? ""
            }
    }
}
