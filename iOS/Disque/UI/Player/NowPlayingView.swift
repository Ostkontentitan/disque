import SwiftUI

/// Full-screen player: cover, track info, scrubber, transport, volume and output.
struct NowPlayingView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(Player.self) private var player
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var isQueuePresented = false

    var body: some View {
        GeometryReader { proxy in
            let isWide = proxy.size.width > proxy.size.height && proxy.size.width > 640
            ZStack {
                Backdrop(request: player.currentTrack.map { library.index.artwork(for: $0) })
                if let track = player.currentTrack {
                    if isWide {
                        HStack(spacing: 56) {
                            cover(track, size: min(proxy.size.height - 80, proxy.size.width / 2 - 80))
                            VStack(spacing: 0) {
                                header
                                Spacer()
                                controls(track)
                                Spacer()
                            }
                            .frame(maxWidth: 460)
                        }
                        .padding(.horizontal, 48)
                        .padding(.vertical, 24)
                    } else {
                        VStack(spacing: 0) {
                            header
                            Spacer(minLength: 12)
                            cover(track, size: min(proxy.size.width - 56, proxy.size.height * 0.46))
                            Spacer(minLength: 12)
                            controls(track)
                        }
                        .padding(.horizontal, 28)
                        .padding(.bottom, 8)
                    }
                }
            }
        }
        .sheet(isPresented: $isQueuePresented) {
            QueueView()
                .environment(library)
                .environment(player)
                .environment(router)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .onChange(of: player.hasQueue) { _, hasQueue in
            if !hasQueue { dismiss() }
        }
    }

    // MARK: - Parts

    private var header: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 18, weight: .semibold))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Close")
            Spacer()
            if let source = player.sourceName {
                VStack(spacing: 1) {
                    Text("PLAYING FROM")
                        .font(.ui(10.5, .semibold))
                        .tracking(1.2)
                        .foregroundStyle(Theme.tertiaryText)
                    Text(source)
                        .font(.ui(13.5, .semibold))
                        .lineLimit(1)
                }
                .accessibilityElement(children: .combine)
            }
            Spacer()
            if let track = player.currentTrack {
                Menu {
                    TrackMenuItems(track: track)
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 18, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("More")
            } else {
                Color.clear.frame(width: 44, height: 44)
            }
        }
        .buttonStyle(PressableStyle())
        .foregroundStyle(Theme.primaryText)
        .padding(.top, 4)
    }

    private func cover(_ track: Track, size: CGFloat) -> some View {
        ArtworkView(request: library.index.artwork(for: track), pixelSize: 1000, cornerRadius: 12)
            .frame(width: max(size, 0), height: max(size, 0))
            .shadow(color: Theme.shadow(player.isPlaying ? 0.55 : 0.3), radius: player.isPlaying ? 30 : 16, y: player.isPlaying ? 16 : 8)
            .scaleEffect(player.isPlaying ? 1 : 0.86)
            .animation(.spring(duration: 0.45, bounce: 0.25), value: player.isPlaying)
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
    }

    private func controls(_ track: Track) -> some View {
        VStack(spacing: 18) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(track.title)
                        .font(.display(22, .bold))
                        .foregroundStyle(Theme.primaryText)
                        .lineLimit(1)
                    if let artist = library.index.artist(named: track.artist) {
                        Button {
                            router.showArtist(artist.id)
                        } label: {
                            Text(track.artist)
                                .font(.ui(18))
                                .foregroundStyle(Theme.accent)
                                .lineLimit(1)
                        }
                        .buttonStyle(PressableStyle())
                    } else {
                        Text(track.artist)
                            .font(.ui(18))
                            .foregroundStyle(Theme.secondaryText)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                FavoriteButton(isFavorite: library.isFavorite(track), size: 22) {
                    library.toggleFavorite(track)
                }
            }

            ScrubBar()

            TransportControls()
                .padding(.vertical, 2)

            HStack(spacing: 10) {
                Image(systemName: "speaker.fill")
                SystemVolumeSlider()
                    .frame(height: 34)
                Image(systemName: "speaker.wave.3.fill")
            }
            .font(.system(size: 12))
            .foregroundStyle(Theme.tertiaryText)

            HStack {
                RoutePickerButton()
                    .frame(width: 44, height: 44)
                    .accessibilityLabel("Output")
                Spacer()
                QualityBadge(text: track.qualityLabel)
                Spacer()
                Button {
                    isQueuePresented = true
                } label: {
                    Image(systemName: "list.bullet")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(Theme.secondaryText)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("Queue")
            }
        }
    }
}

/// Blurred cover art washed over the page background.
private struct Backdrop: View {
    let request: ArtworkRequest?

    var body: some View {
        ZStack {
            Theme.background
            ArtworkFill(request: request, pixelSize: 160)
                .scaleEffect(1.4)
                .blur(radius: 60, opaque: true)
                .opacity(0.6)
            LinearGradient(
                colors: [Theme.background.opacity(0.15), Theme.background.opacity(0.75)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}
