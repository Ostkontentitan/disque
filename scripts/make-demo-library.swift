// Generates a small demo library for trying Disque, for example in the iOS Simulator:
// 24 short tone tracks as tagged M4A files with embedded covers, by made-up artists.
// Usage: swift scripts/make-demo-library.swift <output folder>
import AppKit
import AVFoundation

struct AlbumSpec {
    let artist: String
    let title: String
    let year: Int
    let genre: String
    let hue: CGFloat
    let tracks: [(title: String, artist: String?)]
}

let albums: [AlbumSpec] = [
    AlbumSpec(artist: "The Night Ferries", title: "Harbour Lights", year: 2019, genre: "Indie", hue: 0.58,
              tracks: [("Departure Bell", nil), ("Salt on the Windows", nil), ("Lantern Row", nil), ("Fog Signal", nil), ("Last Crossing", nil)]),
    AlbumSpec(artist: "The Night Ferries", title: "Slow Rivers", year: 2016, genre: "Indie", hue: 0.47,
              tracks: [("Undertow", nil), ("Paper Boats", nil), ("Delta", nil), ("Low Water", nil)]),
    AlbumSpec(artist: "Mira Okafor", title: "Paper Planets", year: 2022, genre: "Electronic", hue: 0.83,
              tracks: [("Orbit Theory", nil), ("Static Bloom", nil), ("Glass Moon", nil), ("Afterglow", "Mira Okafor feat. Ada Reyes")]),
    AlbumSpec(artist: "Sam Lindqvist Trio", title: "Blue Hour Sessions", year: 2021, genre: "Jazz", hue: 0.62,
              tracks: [("Prelude in Grey", nil), ("Night Tram", nil), ("Brushes", nil), ("Coda for Lena", nil)]),
    AlbumSpec(artist: "Various Artists", title: "Summer Tapes", year: 2023, genre: "Pop", hue: 0.08,
              tracks: [("Sunburn", "Mira Okafor"), ("Polaroid", "The Night Ferries"), ("Cherry Soda", "Lumen Park"), ("Heatwave", "Ada Reyes")]),
    AlbumSpec(artist: "Ada Reyes", title: "Field Notes", year: 2024, genre: "Folk", hue: 0.3,
              tracks: [("Morning Frost", nil), ("Hollow Oak", nil), ("Letters Home", nil)]),
]

guard CommandLine.arguments.count == 2 else {
    print("Usage: swift scripts/make-demo-library.swift <output folder>")
    exit(1)
}
let output = URL(fileURLWithPath: CommandLine.arguments[1])
let scratch = FileManager.default.temporaryDirectory.appendingPathComponent("disque-demo-\(UUID().uuidString)")
try FileManager.default.createDirectory(at: scratch, withIntermediateDirectories: true)

func cover(_ spec: AlbumSpec) -> Data {
    let size = 600
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let rect = NSRect(x: 0, y: 0, width: size, height: size)
    NSGradient(colors: [
        NSColor(hue: spec.hue, saturation: 0.55, brightness: 0.85, alpha: 1),
        NSColor(hue: (spec.hue + 0.08).truncatingRemainder(dividingBy: 1), saturation: 0.7, brightness: 0.35, alpha: 1),
    ])!.draw(in: rect, angle: -60)
    for i in 0..<5 {
        let r = CGFloat(60 + i * 45)
        let circle = NSBezierPath(ovalIn: NSRect(x: 380 - r, y: 380 - r, width: r * 2, height: r * 2))
        circle.lineWidth = 6
        NSColor.white.withAlphaComponent(0.10 + CGFloat(i) * 0.03).setStroke()
        circle.stroke()
    }
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .left
    let title = NSAttributedString(string: spec.title.uppercased(), attributes: [
        .font: NSFont.systemFont(ofSize: 46, weight: .heavy),
        .foregroundColor: NSColor.white,
        .paragraphStyle: paragraph,
        .kern: 1.5,
    ])
    title.draw(in: NSRect(x: 40, y: 70, width: 520, height: 120))
    let artist = NSAttributedString(string: spec.artist, attributes: [
        .font: NSFont.systemFont(ofSize: 26, weight: .medium),
        .foregroundColor: NSColor.white.withAlphaComponent(0.8),
    ])
    artist.draw(at: NSPoint(x: 42, y: 40))
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .jpeg, properties: [.compressionFactor: 0.85])!
}

/// A few seconds of soft chords, different per track.
func writeTone(to url: URL, seed: Int, seconds: Double) throws {
    let rate = 44_100.0
    let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 2)!
    let file = try AVAudioFile(forWriting: url, settings: format.settings)
    let frames = AVAudioFrameCount(rate * seconds)
    let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
    buffer.frameLength = frames
    let roots: [Double] = [220, 246.94, 261.63, 293.66, 329.63, 196]
    let root = roots[seed % roots.count]
    let chord = [root, root * 1.25, root * 1.5, root * 2]
    let left = buffer.floatChannelData![0], right = buffer.floatChannelData![1]
    for i in 0..<Int(frames) {
        let t = Double(i) / rate
        let beat = 0.5 + 0.5 * sin(2 * .pi * t / 2.0)
        var sample = 0.0
        for (n, f) in chord.enumerated() {
            let wobble = 1 + 0.002 * sin(2 * .pi * 0.3 * t + Double(n))
            sample += sin(2 * .pi * f * wobble * t) / Double(chord.count)
        }
        let fade = min(1, t / 0.5, (seconds - t) / 1.0)
        let value = Float(sample * 0.25 * (0.6 + 0.4 * beat) * max(fade, 0))
        left[i] = value
        right[i] = value
    }
    try file.write(from: buffer)
}

func metadata(_ identifier: AVMetadataIdentifier, _ value: Any) -> AVMetadataItem {
    let item = AVMutableMetadataItem()
    item.identifier = identifier
    item.value = value as? NSCopying & NSObjectProtocol
    if identifier == .iTunesMetadataCoverArt { item.dataType = kCMMetadataBaseDataType_JPEG as String }
    return item
}

var seed = 0
for spec in albums {
    let folder = output.appendingPathComponent(spec.artist).appendingPathComponent(spec.title)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let art = cover(spec)
    for (number, track) in spec.tracks.enumerated() {
        seed += 1
        let wav = scratch.appendingPathComponent("\(seed).caf")
        try writeTone(to: wav, seed: seed, seconds: 24 + Double(seed % 5) * 7)
        let name = String(format: "%02d %@.m4a", number + 1, track.title)
        let destination = folder.appendingPathComponent(name)
        try? FileManager.default.removeItem(at: destination)
        let asset = AVURLAsset(url: wav)
        let session = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A)!
        var items = [
            metadata(.iTunesMetadataSongName, track.title as NSString),
            metadata(.iTunesMetadataArtist, (track.artist ?? spec.artist) as NSString),
            metadata(.iTunesMetadataAlbum, spec.title as NSString),
            metadata(.iTunesMetadataUserGenre, spec.genre as NSString),
            metadata(.iTunesMetadataReleaseDate, String(spec.year) as NSString),
            metadata(.iTunesMetadataCoverArt, art as NSData),
        ]
        if spec.artist == "Various Artists" {
            items.append(metadata(.iTunesMetadataAlbumArtist, "Various Artists" as NSString))
        }
        let trackNumber = Data([0, 0, 0, UInt8(number + 1), 0, UInt8(spec.tracks.count), 0, 0])
        items.append(metadata(.iTunesMetadataTrackNumber, trackNumber as NSData))
        session.metadata = items
        try await session.export(to: destination, as: .m4a)
        print("wrote \(spec.artist) / \(spec.title) / \(name)")
    }
}
try? FileManager.default.removeItem(at: scratch)
