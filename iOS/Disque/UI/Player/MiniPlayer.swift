import SwiftUI

/// The bar above the tab bar showing what's playing. Tapping it opens Now Playing.
struct MiniPlayer: View {
    @Environment(LibraryStore.self) private var library
    @Environment(Player.self) private var player
    @Environment(AppRouter.self) private var router
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    var body: some View {
        HStack(spacing: 12) {
            if let track = player.currentTrack {
                Button {
                    router.isNowPlayingPresented = true
                } label: {
                    HStack(spacing: 12) {
                        ArtworkView(request: library.index.artwork(for: track), pixelSize: 120, cornerRadius: 6)
                            .frame(width: 34, height: 34)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(track.title)
                                .font(.ui(14.5, .semibold))
                                .foregroundStyle(Theme.primaryText)
                            Text(track.artist)
                                .font(.ui(12.5))
                                .foregroundStyle(Theme.secondaryText)
                        }
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .contentShape(Rectangle())
                }
                .accessibilityElement(children: .combine)
                .accessibilityHint("Opens Now Playing")

                Button {
                    player.togglePlayPause()
                } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 19, weight: .semibold))
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 38, height: 38)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(player.isPlaying ? "Pause" : "Play")
                if placement != .inline {
                    Button {
                        player.next()
                    } label: {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 17, weight: .semibold))
                            .frame(width: 38, height: 38)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Next Track")
                }
            } else {
                Text("Not Playing")
                    .font(.ui(14.5, .medium))
                    .foregroundStyle(Theme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(PressableStyle())
        .foregroundStyle(Theme.primaryText)
        .padding(.leading, 10)
        .padding(.trailing, 8)
    }
}
