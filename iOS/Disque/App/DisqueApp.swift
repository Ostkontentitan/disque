import SwiftUI

@main
struct DisqueApp: App {
    @State private var library = LibraryStore()
    @State private var player = Player()
    @State private var router = AppRouter()
    @State private var wasInBackground = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(library)
                .environment(player)
                .environment(router)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background:
                wasInBackground = true
                player.saveState()
                library.saveStateNow(synchronously: true)
            case .active:
                // There are no file system events on iOS: look for files added in Files or Finder
                // whenever the app comes back.
                if wasInBackground {
                    wasInBackground = false
                    library.rescan()
                }
            default:
                break
            }
        }
    }
}
