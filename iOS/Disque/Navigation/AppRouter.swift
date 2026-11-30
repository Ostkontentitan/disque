import Foundation
import Observation

enum AppTab: Hashable {
    case library, favorites, recent, playlists, search
}

/// Pages pushed onto a tab's navigation stack.
enum Destination: Hashable {
    case album(String)
    case artist(String)
    case genre(String)
    case playlist(UUID)
}

enum LibrarySection: String, CaseIterable, Identifiable {
    case albums, artists, tracks, genres

    var id: String { rawValue }

    var title: String {
        switch self {
        case .albums: "Albums"
        case .artists: "Artists"
        case .tracks: "Tracks"
        case .genres: "Genres"
        }
    }
}

enum FavoritesSection: String, CaseIterable, Identifiable {
    case albums, tracks, artists

    var id: String { rawValue }

    var title: String {
        switch self {
        case .albums: "Albums"
        case .tracks: "Tracks"
        case .artists: "Artists"
        }
    }
}

struct PlaylistRequest: Identifiable {
    let id = UUID()
    let tracks: [Track]
    /// Open the new playlist once it's created (when made from the Playlists tab).
    let opensPlaylist: Bool
}

/// Navigation state: the selected tab, each tab's stack of pages, and app-wide sheets and dialogs.
@MainActor
@Observable
final class AppRouter {
    var tab: AppTab = .library
    private var paths: [AppTab: [Destination]] = [:]
    var searchText = ""

    var isNowPlayingPresented = false
    var isSettingsPresented = false
    var newPlaylistRequest: PlaylistRequest?
    var renamePlaylist: Playlist?
    var deletePlaylist: Playlist?

    func path(for tab: AppTab) -> [Destination] {
        paths[tab] ?? []
    }

    func setPath(_ path: [Destination], for tab: AppTab) {
        paths[tab] = path
    }

    /// Opens a page on the current tab, closing the Now Playing screen if it's up.
    func show(_ destination: Destination) {
        isNowPlayingPresented = false
        isSettingsPresented = false
        var path = paths[tab] ?? []
        guard path.last != destination else { return }
        path.append(destination)
        paths[tab] = path
    }

    func showAlbum(_ id: String) { show(.album(id)) }
    func showArtist(_ id: String) { show(.artist(id)) }

    func requestNewPlaylist(with tracks: [Track] = [], opensPlaylist: Bool = false) {
        newPlaylistRequest = PlaylistRequest(tracks: tracks, opensPlaylist: opensPlaylist)
    }

    /// Leaves a playlist's page after the playlist was deleted.
    func playlistDeleted(_ id: UUID) {
        for (tab, path) in paths {
            paths[tab] = path.filter { $0 != .playlist(id) }
        }
    }
}
