#if os(iOS)
import Foundation

/// iOS apps can only read folders outside their sandbox that the user picked in the Files picker.
/// Each picked folder is remembered as a bookmark and reopened (security-scoped) at launch.
/// The app's own Documents folder (Files › On My iPhone › Disque) is always part of the library.
@MainActor
enum FolderAccess {
    private struct Stored: Codable {
        var path: String
        var bookmark: Data
    }

    private static let bookmarksKey = "libraryFolderBookmarks"
    private static let documentsKey = "libraryDocumentsPath"
    /// Folders whose security-scoped access is currently open, by path.
    private static var openURLs: [String: URL] = [:]

    static var documentsPath: String { normalizedPath(URL.documentsDirectory) }

    static func normalizedPath(_ url: URL) -> String {
        url.resolvingSymlinksInPath().standardizedFileURL.path
    }

    /// Reopens the remembered folders. `moved` maps paths saved earlier to where those folders are now:
    /// the app's own container path can change between installs, and picked folders can be moved.
    /// Folders that can't be reached right now (e.g. on a disconnected drive) keep their saved path.
    static func openAll() -> (folders: [String], moved: [String: String]) {
        var moved: [String: String] = [:]
        let documents = documentsPath
        try? FileManager.default.createDirectory(atPath: documents, withIntermediateDirectories: true)
        if let previous = UserDefaults.standard.string(forKey: documentsKey), previous != documents {
            moved[previous] = documents
        }
        UserDefaults.standard.set(documents, forKey: documentsKey)

        var folders = [documents]
        var stored = load()
        for i in stored.indices {
            var isStale = false
            if let url = try? URL(resolvingBookmarkData: stored[i].bookmark, bookmarkDataIsStale: &isStale) {
                _ = url.startAccessingSecurityScopedResource()
                let path = normalizedPath(url)
                if path != stored[i].path {
                    moved[stored[i].path] = path
                    stored[i].path = path
                }
                if isStale, let fresh = try? url.bookmarkData() {
                    stored[i].bookmark = fresh
                }
                openURLs[path] = url
            }
            if !folders.contains(stored[i].path) { folders.append(stored[i].path) }
        }
        save(stored)
        return (folders, moved)
    }

    /// Opens a folder picked in the Files picker and remembers it. Returns its path,
    /// or `nil` if the folder can't be read.
    static func open(_ url: URL) -> String? {
        let path = normalizedPath(url)
        if path == documentsPath || LibraryStore.path(path, isInside: documentsPath) { return path }
        let started = url.startAccessingSecurityScopedResource()
        guard let bookmark = try? url.bookmarkData() else {
            if started { url.stopAccessingSecurityScopedResource() }
            return nil
        }
        var stored = load()
        stored.removeAll { $0.path == path }
        stored.append(Stored(path: path, bookmark: bookmark))
        save(stored)
        openURLs[path]?.stopAccessingSecurityScopedResource()
        openURLs[path] = url
        return path
    }

    /// Forgets (and closes) every remembered folder that is no longer in `folders`.
    static func retain(only folders: [String]) {
        let keep = Set(folders)
        save(load().filter { keep.contains($0.path) })
        for (path, url) in openURLs where !keep.contains(path) {
            url.stopAccessingSecurityScopedResource()
            openURLs[path] = nil
        }
    }

    private static func load() -> [Stored] {
        guard let data = UserDefaults.standard.data(forKey: bookmarksKey) else { return [] }
        return (try? JSONDecoder().decode([Stored].self, from: data)) ?? []
    }

    private static func save(_ stored: [Stored]) {
        if let data = try? JSONEncoder().encode(stored) {
            UserDefaults.standard.set(data, forKey: bookmarksKey)
        }
    }
}
#endif
