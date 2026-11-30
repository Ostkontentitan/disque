import SwiftUI

enum TrackRowStyle: Equatable {
    /// Album page: track numbers instead of artwork; the artist only when it differs from the album's.
    case album(albumArtist: String)
    /// Artwork, title, artist and album.
    case list
    /// Artwork, title and album (the artist is the page's subject).
    case artist
}

/// A tappable track: tap plays it, the "…" button and a long press open its menu,
/// and in lists a swipe adds it to the queue.
struct TrackRow: View {
    let track: Track
    var style: TrackRowStyle = .list
    var number: Int = 0
    /// Shown instead of the duration (e.g. when the track was played).
    var detail: String?
    var onRemoveFromPlaylist: (() -> Void)?
    let onPlay: () -> Void

    @Environment(LibraryStore.self) private var library
    @Environment(Player.self) private var player

    var body: some View {
        let isCurrent = player.currentTrackID == track.id
        HStack(spacing: 0) {
            Button(action: onPlay) {
                HStack(spacing: 14) {
                    leading(isCurrent: isCurrent)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(track.title)
                            .font(.ui(16, .medium))
                            .foregroundStyle(isCurrent ? Theme.accent : Theme.primaryText)
                            .lineLimit(1)
                        if let subtitle {
                            Text(subtitle)
                                .font(.ui(13.5))
                                .foregroundStyle(Theme.secondaryText)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 6)
                    if library.isFavorite(track) {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Theme.accent)
                            .accessibilityLabel("Favorite")
                    }
                    Text(detail ?? Formatters.duration(track.duration))
                        .font(.ui(13.5).monospacedDigit())
                        .foregroundStyle(Theme.tertiaryText)
                        .lineLimit(1)
                }
                .padding(.leading, Theme.pagePadding)
                .padding(.vertical, showsArtwork ? 8 : 13)
                .contentShape(Rectangle())
            }
            .buttonStyle(RowButtonStyle())
            .accessibilityHint("Plays the track")

            Menu {
                TrackMenuItems(track: track, onRemoveFromPlaylist: onRemoveFromPlaylist)
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.secondaryText)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("More")
            .padding(.trailing, Theme.pagePadding - 14)
        }
        .contextMenu {
            TrackMenuItems(track: track, onRemoveFromPlaylist: onRemoveFromPlaylist)
        }
        .swipeActions(edge: .leading) {
            Button {
                player.playNext([track])
            } label: {
                Label("Play Next", systemImage: "text.line.first.and.arrowtriangle.forward")
            }
            .tint(Theme.accent)
        }
        .swipeActions(edge: .trailing) {
            Button {
                player.addToQueue([track])
            } label: {
                Label("Add to Queue", systemImage: "text.line.last.and.arrowtriangle.forward")
            }
            .tint(.orange)
        }
    }

    private var showsArtwork: Bool {
        if case .album = style { return false }
        return true
    }

    private var subtitle: String? {
        switch style {
        case .album(let albumArtist):
            return Artist.makeID(albumArtist) == Artist.makeID(track.artist) ? nil : track.artist
        case .list:
            return "\(track.artist) · \(track.album)"
        case .artist:
            return track.album
        }
    }

    @ViewBuilder
    private func leading(isCurrent: Bool) -> some View {
        if showsArtwork {
            ArtworkView(request: library.index.artwork(for: track), pixelSize: 144, cornerRadius: 5)
                .frame(width: 48, height: 48)
                .overlay {
                    if isCurrent {
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(.black.opacity(0.45))
                        EqualizerBars(isAnimating: player.isPlaying, color: .white)
                    }
                }
        } else {
            ZStack {
                if isCurrent {
                    EqualizerBars(isAnimating: player.isPlaying)
                } else {
                    Text("\(number)")
                        .font(.ui(15).monospacedDigit())
                        .foregroundStyle(Theme.tertiaryText)
                }
            }
            .frame(width: 26)
        }
    }
}

extension View {
    /// Lets a row in a `List` draw edge to edge, like it does in a stack.
    func plainListRow() -> some View {
        listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}
