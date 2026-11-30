import UIKit

/// Readable names for library folders, the way the Files app shows them.
@MainActor
enum FolderNames {
    /// "On My iPhone › Disque" (or "On My iPad › Disque"), the app's own Documents folder.
    static var appFolder: String { "On My \(UIDevice.current.model) › Disque" }

    static func display(_ path: String) -> String {
        let documents = FolderAccess.documentsPath
        if path == documents { return appFolder }
        if LibraryStore.path(path, isInside: documents) {
            return appFolder + " › " + components(of: String(path.dropFirst(documents.count)))
        }
        if let range = path.range(of: "/Mobile Documents/com~apple~CloudDocs") {
            let rest = components(of: String(path[range.upperBound...]))
            return rest.isEmpty ? "iCloud Drive" : "iCloud Drive › " + rest
        }
        // Files › On My iPhone, outside any app's folder.
        if let range = path.range(of: "/File Provider Storage") {
            let rest = components(of: String(path[range.upperBound...]))
            return rest.isEmpty ? "On My \(UIDevice.current.model)" : "On My \(UIDevice.current.model) › " + rest
        }
        // External drives: …/LiveFiles/<provider>/<drive>/…
        if let range = path.range(of: "/LiveFiles/") {
            let parts = path[range.upperBound...].split(separator: "/").dropFirst()
            if !parts.isEmpty { return parts.joined(separator: " › ") }
        }
        let parts = path.split(separator: "/").suffix(2)
        return parts.joined(separator: " › ")
    }

    /// The folder's own name.
    static func name(_ path: String) -> String {
        path == FolderAccess.documentsPath ? "Disque" : (path as NSString).lastPathComponent
    }

    private static func components(of relativePath: String) -> String {
        relativePath.split(separator: "/").joined(separator: " › ")
    }
}
