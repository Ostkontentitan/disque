import SwiftUI

/// Focus listening mode: dims the window and shows the current cover enlarged in the center,
/// with the track and playback controls under it. The cover grows out of the player bar's artwork.
/// Closes with Escape, the close button, or a click on the dimmed background.
struct FocusModeView: View {
    static let artworkID = "nowPlayingArtwork"

    let track: Track
    let artworkNamespace: Namespace.ID
    @Environment(LibraryStore.self) private var library
    @Environment(Router.self) private var router

    var body: some View {
        let artwork = library.index.artwork(for: track)
        GeometryReader { proxy in
            let coverSize = Self.coverSize(in: proxy.size)
            ZStack {
                Backdrop()
                    .onTapGesture(perform: close)

                VStack(spacing: 34) {
                    cover(artwork, size: coverSize)
                    VStack(spacing: 16) {
                        trackInfo
                        Scrubber()
                        TransportControls(scale: 1.35)
                    }
                    .frame(width: max(coverSize, 460))
                }
                // Clicks that miss a control shouldn't fall through and close focus mode.
                .contentShape(Rectangle())
                .onTapGesture {}
                .padding(.top, 12)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .overlay(alignment: .top) { topBar }
        .ignoresSafeArea()
        // Always drawn light-on-dark, whatever the window's appearance.
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityLabel("Focus Mode")
    }

    /// As large as the window allows while leaving room for the controls underneath.
    private static func coverSize(in size: CGSize) -> CGFloat {
        let controlsHeight: CGFloat = 330
        return max(min(size.height - controlsHeight, size.width * 0.55, 640), 180)
    }

    // MARK: - Parts

    private func cover(_ artwork: ArtworkRequest, size: CGFloat) -> some View {
        ZStack {
            // The player bar's copy is already loaded, so it fills in while the large one decodes.
            ArtworkFill(request: artwork, pixelSize: 160)
            ArtworkFill(request: artwork, pixelSize: 1200, showsPlaceholder: false)
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .shadow(color: .black.opacity(0.5), radius: 40, y: 20)
        .matchedGeometryEffect(id: Self.artworkID, in: artworkNamespace)
        .frame(width: size, height: size)
        .background {
            // Soft glow in the cover's colors.
            ArtworkFill(request: artwork, pixelSize: 160)
                .frame(width: size, height: size)
                .scaleEffect(1.15)
                .blur(radius: 90)
                .opacity(0.55)
                .allowsHitTesting(false)
        }
        .accessibilityHidden(true)
    }

    private var trackInfo: some View {
        let album = library.index.album(for: track)
        let artist = library.index.artist(named: track.artist)
        return HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                LinkText(text: track.title, font: .display(22, .bold), color: Theme.primaryText) {
                    if let album { leave { router.showAlbum(album.id) } }
                }
                HStack(spacing: 6) {
                    if let artist {
                        LinkText(text: track.artist, font: .ui(15)) { leave { router.showArtist(artist.id) } }
                    } else {
                        Text(track.artist).font(.ui(15)).foregroundStyle(Theme.secondaryText).lineLimit(1)
                    }
                    if !track.album.isEmpty {
                        Text("·").font(.ui(15)).foregroundStyle(Theme.tertiaryText)
                        if let album {
                            LinkText(text: track.album, font: .ui(15)) { leave { router.showAlbum(album.id) } }
                        } else {
                            Text(track.album).font(.ui(15)).foregroundStyle(Theme.secondaryText).lineLimit(1)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            FavoriteButton(isFavorite: library.isFavorite(track), size: 19) {
                library.toggleFavorite(track)
            }
        }
    }

    private var topBar: some View {
        ZStack(alignment: .trailing) {
            // The title bar is hidden, so keep the window draggable from the top edge.
            WindowDragArea()
            CircleIconButton(systemImage: "xmark", size: 34, iconSize: 13, help: "Exit Focus Mode (Esc)", action: close)
                .keyboardShortcut(.cancelAction)
                .padding(.trailing, 18)
        }
        .frame(height: 64)
    }

    private func close() {
        router.showFocusMode = false
    }

    /// Navigates somewhere in the library and drops back to the normal window to show it.
    private func leave(_ navigate: () -> Void) {
        navigate()
        close()
    }
}

/// Dims the window behind focus mode.
private struct Backdrop: View {
    var body: some View {
        Color.black.opacity(0.86)
            .contentShape(Rectangle())
    }
}
