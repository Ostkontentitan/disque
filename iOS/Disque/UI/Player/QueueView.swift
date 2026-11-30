import SwiftUI

struct QueueView: View {
    @Environment(Player.self) private var player
    @Environment(\.dismiss) private var dismiss
    @State private var editMode: EditMode = .inactive

    var body: some View {
        NavigationStack {
            Group {
                if player.queue.isEmpty {
                    EmptyStateView(
                        systemImage: "list.bullet",
                        title: "Queue is empty",
                        message: "Play an album, or touch and hold a track and choose Add to Queue."
                    )
                    .frame(maxHeight: .infinity)
                } else {
                    List {
                        if let entry = player.currentEntry {
                            Section("Now Playing") {
                                QueueRow(entry: entry, isCurrent: true)
                            }
                        }
                        Section {
                            if player.upcoming.isEmpty {
                                Text(player.repeatMode == .off ? "Nothing up next." : "The queue repeats from the start.")
                                    .font(.ui(14))
                                    .foregroundStyle(Theme.tertiaryText)
                            }
                            ForEach(player.upcoming) { entry in
                                QueueRow(entry: entry, isCurrent: false)
                            }
                            .onMove { source, destination in
                                player.moveUpcoming(from: source, to: destination)
                            }
                            .onDelete { offsets in
                                let ids = offsets.map { player.upcoming[$0].id }
                                for id in ids { player.remove(id) }
                            }
                        } header: {
                            HStack {
                                Text("Up Next")
                                Spacer()
                                if !player.upcoming.isEmpty {
                                    Text(upcomingSummary)
                                        .textCase(nil)
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                    .environment(\.editMode, $editMode)
                }
            }
            .navigationTitle("Queue")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    if !player.upcoming.isEmpty {
                        Button("Clear") { player.clearUpcoming() }
                        Button(editMode.isEditing ? "Done" : "Edit") {
                            withAnimation { editMode = editMode.isEditing ? .inactive : .active }
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
            .safeAreaInset(edge: .top) {
                if let source = player.sourceName {
                    Text("Playing from \(source)")
                        .font(.ui(13))
                        .foregroundStyle(Theme.tertiaryText)
                        .lineLimit(1)
                        .padding(.horizontal, Theme.pagePadding)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var upcomingSummary: String {
        let upcoming = player.upcoming
        return "\(Formatters.count(upcoming.count, "track")) · \(Formatters.longDuration(upcoming.reduce(0) { $0 + $1.track.duration }))"
    }
}

private struct QueueRow: View {
    let entry: QueueEntry
    let isCurrent: Bool
    @Environment(LibraryStore.self) private var library
    @Environment(Player.self) private var player

    var body: some View {
        Button {
            if isCurrent { player.togglePlayPause() } else { player.jump(to: entry.id) }
        } label: {
            HStack(spacing: 12) {
                ArtworkView(request: library.index.artwork(for: entry.track), pixelSize: 120, cornerRadius: 4)
                    .frame(width: 44, height: 44)
                    .overlay {
                        if isCurrent {
                            RoundedRectangle(cornerRadius: 4, style: .continuous).fill(.black.opacity(0.45))
                            EqualizerBars(isAnimating: player.isPlaying, color: .white)
                        }
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.track.title)
                        .font(.ui(15.5, .medium))
                        .foregroundStyle(isCurrent ? Theme.accent : Theme.primaryText)
                    Text(entry.track.artist)
                        .font(.ui(13))
                        .foregroundStyle(Theme.secondaryText)
                }
                .lineLimit(1)
                Spacer(minLength: 4)
                Text(Formatters.duration(entry.track.duration))
                    .font(.ui(13).monospacedDigit())
                    .foregroundStyle(Theme.tertiaryText)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(isCurrent ? "Plays or pauses" : "Plays this track")
    }
}
