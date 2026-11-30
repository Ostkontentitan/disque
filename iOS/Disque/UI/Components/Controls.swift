import SwiftUI

// MARK: - Buttons

/// Capsule button used for primary page actions ("Play", "Shuffle").
struct PillButtonStyle: ButtonStyle {
    var prominent = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.ui(16, .semibold))
            .foregroundStyle(prominent ? .white : Theme.accent)
            .padding(.horizontal, 22)
            .frame(minHeight: 48)
            .background(Capsule().fill(prominent ? Theme.accent : Theme.control))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .contentShape(Capsule())
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

/// Plain button that shrinks a little and dims while pressed.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .opacity(configuration.isPressed ? 0.75 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

/// Row-wide button that highlights the row while pressed.
struct RowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Theme.selected.opacity(configuration.isPressed ? 1 : 0))
    }
}

/// "Play" and "Shuffle" side by side, filling the width.
struct PlayShuffleButtons: View {
    var isPlaying = false
    var isEnabled = true
    let play: () -> Void
    let shuffle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: play) {
                Label(isPlaying ? "Pause" : "Play", systemImage: isPlaying ? "pause.fill" : "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(PillButtonStyle())
            Button(action: shuffle) {
                Label("Shuffle", systemImage: "shuffle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(PillButtonStyle(prominent: false))
        }
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.5)
    }
}

/// Heart toggle.
struct FavoriteButton: View {
    let isFavorite: Bool
    var size: CGFloat = 18
    var inactiveColor: Color = Theme.secondaryText
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isFavorite ? "heart.fill" : "heart")
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(isFavorite ? Theme.accent : inactiveColor)
                .contentTransition(.symbolEffect(.replace))
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .sensoryFeedback(.selection, trigger: isFavorite)
        .accessibilityLabel(isFavorite ? "Remove from Favorites" : "Add to Favorites")
    }
}

// MARK: - Text

struct QualityBadge: View {
    let text: String

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "waveform")
                .font(.system(size: 9, weight: .bold))
            Text(text)
                .font(.ui(11, .semibold))
                .tracking(0.3)
        }
        .foregroundStyle(Theme.secondaryText)
        .padding(.horizontal, 8)
        .frame(height: 22)
        .background(RoundedRectangle(cornerRadius: 5).strokeBorder(Theme.border, lineWidth: 1))
        .lineLimit(1)
        .fixedSize()
    }
}

/// Small spaced capitals above a page title ("ALBUM", "ARTIST").
struct Kicker: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.ui(11, .bold))
            .tracking(1.6)
            .foregroundStyle(Theme.secondaryText)
    }
}

struct SectionTitle: View {
    let title: String
    var subtitle: String?
    var action: (title: String, run: () -> Void)?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.display(21, .bold))
                .foregroundStyle(Theme.primaryText)
            if let subtitle {
                Text(subtitle)
                    .font(.ui(14))
                    .foregroundStyle(Theme.tertiaryText)
            }
            Spacer()
            if let action {
                Button(action.title, action: action.run)
                    .font(.ui(15, .medium))
                    .foregroundStyle(Theme.accent)
            }
        }
    }
}

// MARK: - Page chrome

/// Horizontal text tabs with an animated accent underline.
struct TabStrip<Tab: Hashable & Identifiable>: View {
    let tabs: [Tab]
    let title: (Tab) -> String
    @Binding var selection: Tab
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 22) {
            ForEach(tabs) { tab in
                let isSelected = tab == selection
                Button {
                    selection = tab
                } label: {
                    VStack(spacing: 8) {
                        Text(title(tab))
                            .font(.ui(15.5, isSelected ? .semibold : .medium))
                            .foregroundStyle(isSelected ? Theme.primaryText : Theme.secondaryText)
                        ZStack {
                            if isSelected {
                                Capsule()
                                    .fill(Theme.accent)
                                    .matchedGeometryEffect(id: "underline", in: namespace)
                            }
                        }
                        .frame(height: 2.5)
                    }
                    .fixedSize()
                    .padding(.top, 10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Theme.pagePadding)
        .sensoryFeedback(.selection, trigger: selection)
        .animation(.snappy(duration: 0.25), value: selection)
    }
}

/// A scrolling page whose header (a tab strip) scrolls up under the large title and then stays
/// pinned below the navigation bar. The page returns to the top when `resetID` changes.
/// (A top `safeAreaBar` would blur the large title, so the header lives in the content.)
struct PinnedHeaderScroll<ResetID: Equatable, Header: View, Content: View>: View {
    let resetID: ResetID
    @ViewBuilder var header: Header
    @ViewBuilder var content: Content

    private static var topID: String { "pinned-header-scroll-top" }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    Color.clear.frame(height: 0).id(Self.topID)
                    LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                        Section {
                            content
                        } header: {
                            header
                                .background(Theme.background)
                                .overlay(alignment: .bottom) { Divider() }
                        }
                    }
                }
            }
            .onChange(of: resetID) {
                proxy.scrollTo(Self.topID, anchor: .top)
            }
        }
    }
}

/// Thin progress line with a caption, shown while the library is being scanned.
struct ScanStatus: View {
    @Environment(LibraryStore.self) private var library

    var body: some View {
        if library.isScanning && library.scanTotal > 0 {
            VStack(alignment: .leading, spacing: 6) {
                ProgressView(value: Double(library.scanCompleted), total: Double(max(library.scanTotal, 1)))
                    .progressViewStyle(.linear)
                Text("Reading \(library.scanCompleted) of \(library.scanTotal) files…")
                    .font(.ui(12))
                    .foregroundStyle(Theme.tertiaryText)
            }
            .padding(.horizontal, Theme.pagePadding)
            .padding(.vertical, 8)
            .transition(.opacity)
        }
    }
}

struct EmptyStateView<Actions: View>: View {
    let systemImage: String
    let title: String
    let message: String
    @ViewBuilder var actions: Actions

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(Theme.tertiaryText)
                .padding(.bottom, 4)
            Text(title)
                .font(.display(21, .bold))
                .foregroundStyle(Theme.primaryText)
                .multilineTextAlignment(.center)
            Text(message)
                .font(.ui(15))
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 360)
            actions
                .padding(.top, 8)
        }
        .padding(32)
        .frame(maxWidth: .infinity)
    }
}

extension EmptyStateView where Actions == EmptyView {
    init(systemImage: String, title: String, message: String) {
        self.init(systemImage: systemImage, title: title, message: message) { EmptyView() }
    }
}

struct Wordmark: View {
    var size: CGFloat = 24

    var body: some View {
        HStack(spacing: size * 0.4) {
            VinylMark(size: size)
            Text("disque")
                .font(.system(size: size, weight: .heavy, design: .rounded))
                .tracking(-0.6)
                .foregroundStyle(Theme.primaryText)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Disque")
    }
}

extension Theme {
    static let pagePadding: CGFloat = 20
}
