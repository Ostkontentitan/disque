import AVKit
import MediaPlayer
import SwiftUI

/// Seek bar with elapsed and remaining time. Dragging moves the position relative to where
/// the finger started, so touching the bar never jumps.
struct ScrubBar: View {
    @Environment(Player.self) private var player
    @State private var dragValue: Double?
    @State private var dragStart: Double = 0

    var body: some View {
        let duration = max(player.duration, 0)
        let value = dragValue ?? player.currentTime
        let fraction = duration > 0 ? min(max(value / duration, 0), 1) : 0
        let isDragging = dragValue != nil
        VStack(spacing: 4) {
            GeometryReader { proxy in
                let width = max(proxy.size.width, 1)
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.sliderTrack)
                    Capsule()
                        .fill(isDragging ? Theme.primaryText : Theme.sliderFill)
                        .frame(width: width * fraction)
                }
                .frame(height: isDragging ? 11 : 7)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { gesture in
                            guard duration > 0 else { return }
                            if dragValue == nil { dragStart = player.currentTime }
                            dragValue = min(max(dragStart + gesture.translation.width / width * duration, 0), duration)
                        }
                        .onEnded { _ in
                            if let dragValue { player.seek(to: dragValue) }
                            dragValue = nil
                        }
                )
                .animation(.spring(duration: 0.25), value: isDragging)
            }
            .frame(height: 28)
            HStack {
                Text(Formatters.duration(value))
                Spacer()
                Text("-" + Formatters.duration(max(duration - value, 0)))
            }
            .font(.ui(12, .medium).monospacedDigit())
            .foregroundStyle(isDragging ? Theme.secondaryText : Theme.tertiaryText)
        }
        .disabled(player.currentTrack == nil)
        .accessibilityElement()
        .accessibilityLabel("Position")
        .accessibilityValue("\(Formatters.duration(value)) of \(Formatters.duration(duration))")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: player.seek(to: player.currentTime + 10)
            case .decrement: player.seek(to: player.currentTime - 10)
            @unknown default: break
            }
        }
    }
}

/// Shuffle · previous · play/pause · next · repeat.
struct TransportControls: View {
    @Environment(Player.self) private var player

    var body: some View {
        HStack {
            modeButton(
                systemImage: "shuffle",
                isOn: player.shuffleEnabled,
                label: player.shuffleEnabled ? "Shuffle On" : "Shuffle Off"
            ) {
                player.toggleShuffle()
            }
            Spacer()
            transportButton("backward.fill", size: 30, label: "Previous Track") { player.previous() }
            Spacer()
            transportButton(player.isPlaying ? "pause.fill" : "play.fill", size: 46, label: player.isPlaying ? "Pause" : "Play") {
                player.togglePlayPause()
            }
            .sensoryFeedback(.impact(weight: .light), trigger: player.isPlaying)
            Spacer()
            transportButton("forward.fill", size: 30, label: "Next Track") { player.next() }
            Spacer()
            modeButton(
                systemImage: player.repeatMode == .one ? "repeat.1" : "repeat",
                isOn: player.repeatMode != .off,
                label: ["Repeat Off", "Repeat All", "Repeat One"][player.repeatMode.rawValue]
            ) {
                player.cycleRepeat()
            }
        }
        .foregroundStyle(Theme.primaryText)
        .disabled(!player.hasQueue)
    }

    private func transportButton(_ systemImage: String, size: CGFloat, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: size, weight: .semibold))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: size + 30, height: size + 30)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(label)
    }

    private func modeButton(systemImage: String, isOn: Bool, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(isOn ? Theme.accent : Theme.secondaryText)
                .frame(width: 40, height: 40)
                .background(Circle().fill(isOn ? Theme.accent.opacity(0.15) : .clear))
                .contentShape(Circle())
        }
        .buttonStyle(PressableStyle())
        .sensoryFeedback(.selection, trigger: isOn)
        .accessibilityLabel(label)
    }
}

/// The system volume slider (the hardware buttons move it too).
struct SystemVolumeSlider: UIViewRepresentable {
    func makeUIView(context: Context) -> MPVolumeView {
        let view = MPVolumeView(frame: .zero)
        view.tintColor = UIColor(Theme.sliderFill)
        return view
    }

    func updateUIView(_ uiView: MPVolumeView, context: Context) {}
}

/// AirPlay and Bluetooth output picker.
struct RoutePickerButton: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let view = AVRoutePickerView()
        view.prioritizesVideoDevices = false
        view.tintColor = UIColor(Theme.secondaryText)
        view.activeTintColor = UIColor(Theme.accent)
        return view
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}
