import Foundation

struct SavedLibraryState: Codable {
    var favoriteTracks: [String: Date] = [:]
    var favoriteAlbums: [String: Date] = [:]
    var favoriteArtists: [String: Date] = [:]
    var playlists: [Playlist] = []
    var history: [HistoryEntry] = []
}

/// Stores the scanned track cache and user state in Application Support/Disque.
enum Persistence {
    private struct TrackCache: Codable {
        var version: Int
        var tracks: [Track]
    }

    private static let cacheVersion = 1

    static let directory: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Disque", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base
    }()

    private static var tracksURL: URL { directory.appendingPathComponent("library.json") }
    private static var stateURL: URL { directory.appendingPathComponent("state.json") }

    static func loadTracks() -> [Track] {
        guard let data = try? Data(contentsOf: tracksURL),
              let cache = try? JSONDecoder().decode(TrackCache.self, from: data),
              cache.version == cacheVersion else { return [] }
        return cache.tracks
    }

    static func saveTracks(_ tracks: [Track]) {
        guard let data = try? JSONEncoder().encode(TrackCache(version: cacheVersion, tracks: tracks)) else { return }
        try? data.write(to: tracksURL, options: .atomic)
    }

    static func deleteTrackCache() {
        try? FileManager.default.removeItem(at: tracksURL)
    }

    static func loadState() -> SavedLibraryState? {
        guard let data = try? Data(contentsOf: stateURL) else { return nil }
        return try? JSONDecoder().decode(SavedLibraryState.self, from: data)
    }

    static func saveState(_ state: SavedLibraryState) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: stateURL, options: .atomic)
    }

    /// Rewrites the paths in the stored library after folders moved.
    static func relocate(_ relocation: PathRelocation) {
        let tracks = loadTracks()
        if !tracks.isEmpty {
            saveTracks(tracks.map { track in
                var moved = track
                moved.path = relocation.path(track.path)
                return moved
            })
        }
        guard var state = loadState() else { return }
        state.favoriteTracks = Dictionary(state.favoriteTracks.map { (relocation.path($0.key), $0.value) }, uniquingKeysWith: max)
        state.favoriteAlbums = Dictionary(state.favoriteAlbums.map { (relocation.albumID($0.key), $0.value) }, uniquingKeysWith: max)
        for i in state.playlists.indices {
            state.playlists[i].trackPaths = state.playlists[i].trackPaths.map(relocation.path)
        }
        for i in state.history.indices {
            state.history[i].path = relocation.path(state.history[i].path)
        }
        saveState(state)
    }
}

/// Maps paths under folders that moved to their new location.
struct PathRelocation: Sendable {
    private let moves: [(from: String, to: String)]

    init(_ moves: [String: String]) {
        // Longest first, so a nested folder wins over its parent.
        self.moves = moves.map { (from: $0.key, to: $0.value) }.sorted { $0.from.count > $1.from.count }
    }

    var isEmpty: Bool { moves.isEmpty }

    func path(_ path: String) -> String {
        for move in moves {
            if path == move.from { return move.to }
            if LibraryStore.path(path, isInside: move.from) { return move.to + path.dropFirst(move.from.count) }
        }
        return path
    }

    /// Album IDs embed the album folder when the album has no album-artist tag ("dir:<folder>|<title>").
    func albumID(_ id: String) -> String {
        guard id.hasPrefix("dir:") else { return id }
        let rest = id.dropFirst(4)
        for move in moves where rest.hasPrefix(move.from + "/") || rest.hasPrefix(move.from + "|") {
            return "dir:" + move.to + rest.dropFirst(move.from.count)
        }
        return id
    }
}
