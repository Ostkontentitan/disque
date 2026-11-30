import SwiftUI

/// Animated "now playing" bars.
struct EqualizerBars: View {
    var isAnimating: Bool
    var color: Color = Theme.accent
    var height: CGFloat = 13

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !isAnimating)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(0..<3, id: \.self) { bar in
                    let phase = Double(bar) * 1.7
                    let speed = 5.2 + Double(bar) * 1.9
                    let level = isAnimating ? 0.28 + 0.72 * abs(sin(t * speed / 2 + phase)) : [0.45, 0.8, 0.6][bar]
                    RoundedRectangle(cornerRadius: 1)
                        .fill(color)
                        .frame(width: 3, height: max(2, height * level))
                }
            }
            .frame(width: 13, height: height, alignment: .bottom)
        }
    }
}

/// Small record glyph used as the app mark.
struct VinylMark: View {
    var size: CGFloat

    var body: some View {
        ZStack {
            Circle().fill(Theme.vinylDisc)
            ForEach(1..<4, id: \.self) { ring in
                Circle()
                    .stroke(Theme.vinylGroove, lineWidth: max(0.5, size * 0.012))
                    .padding(size * (0.06 + CGFloat(ring) * 0.055))
            }
            Circle().fill(Theme.accent).padding(size * 0.3)
            Circle().fill(Theme.sidebar).padding(size * 0.45)
        }
        .frame(width: size, height: size)
    }
}
