# Disque

A calm, album-first music player for Mac, iPhone and iPad, made for your local music collection. Point it at your music folders and it turns them into a library of covers, artists and genres you can browse. There's no streaming service, no account and nothing to import.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/library-dark.webp">
  <img src="docs/screenshots/library-light.webp" alt="Disque's library: a grid of album covers with a sidebar on the left and the player bar along the bottom">
</picture>

## What it does

- **Uses your folders as they are.** Add one or more music folders and Disque picks up everything inside, cover art included. When you add or change files, the library updates by itself.
- **Puts albums first.** Browse by album, artist, track or genre. Album and artist pages sit on a soft, blurred version of the cover art, with "More by…" and "Appears on" sections to keep you exploring.
- **Keeps track of what you like.** Favorite albums, tracks and artists, look back at what you played recently, and make playlists from anything in your library.
- **Finds things fast.** Search covers artists, albums and tracks.
- **Has a proper queue.** Play next, add to queue, drag to reorder, shuffle and repeat. Tracks run into each other with barely a gap, the media keys and Control Center work, and Disque picks up where you left off when you reopen it.
- **Fits in on your Mac.** Light and dark mode follow your system setting, and you can choose the font in Settings.

It's built around MP3, but M4A/AAC, FLAC, WAV and AIFF files play too.

<table>
  <tr>
    <td><img src="docs/screenshots/album-light.webp" alt="An album page in light mode"></td>
    <td><img src="docs/screenshots/album-dark.webp" alt="The same album page in dark mode"></td>
  </tr>
</table>

## On iPhone and iPad

Disque also comes as a matching app for iPhone and iPad, built from the same code as the Mac app. It has the same library, favorites, playlists, history and queue, laid out for touch: tabs for Library, Favorites, Recent, Playlists and Search, a mini player above the tab bar, and a full-screen Now Playing view with AirPlay. Music keeps playing in the background and from the lock screen.

<table>
  <tr>
    <td>
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/iphone-library-dark.webp">
        <img src="docs/screenshots/iphone-library-light.webp" width="250" alt="Disque on iPhone: a two-column grid of album covers with the mini player and tab bar at the bottom">
      </picture>
    </td>
    <td>
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/iphone-album-dark.webp">
        <img src="docs/screenshots/iphone-album-light.webp" width="250" alt="An album page on iPhone: the cover, Play and Shuffle buttons and the track list">
      </picture>
    </td>
    <td>
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/iphone-nowplaying-dark.webp">
        <img src="docs/screenshots/iphone-nowplaying-light.webp" width="250" alt="The full-screen Now Playing view on iPhone: a large cover, the progress bar and playback controls">
      </picture>
    </td>
  </tr>
</table>

On iPad the tabs turn into a sidebar, which leaves room for more covers.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/ipad-library-dark.webp">
  <img src="docs/screenshots/ipad-library-light.webp" alt="Disque on iPad in landscape: a sidebar with Library, Favorites, Recent, Playlists and Search next to a grid of album covers">
</picture>

There are two ways to get music in:

- **Add a folder** from iCloud Drive, the device itself or a connected drive. Disque remembers it and reads it in place.
- **Copy music to Disque.** Anything in Files › On My iPhone › Disque is always part of the library. From a Mac, drag folders onto Disque in Finder's Files tab while your iPhone is connected.

iOS doesn't tell apps when files change, so Disque checks for new music each time you open it. You can also pull down in Library.

## Keyboard shortcuts (Mac)

| Shortcut | Action |
| --- | --- |
| Space | Play / pause |
| ⌘→ / ⌘← | Next / previous track |
| ⌘↑ / ⌘↓ | Volume up / down |
| ⌘F | Search |
| ⌘[ / ⌘] | Back / forward |
| ⌘L | Go to the album that's playing |
| ⌘1 / ⌘2 / ⌘3 | Library / Favorites / Recently Played |
| ⌘O | Add a music folder |
| ⌘R | Rescan the library |
| ⌘N | New playlist |
| ⌥⌘U | Show / hide the queue |

You can also drag a folder onto the window to add it.

## Building it yourself

Disque runs on macOS 15 or later. To build it you need Swift 6, which comes with Xcode or the Command Line Tools.

```bash
scripts/build-app.sh
open build/Disque.app
```

The script puts a ready-to-run `Disque.app` in the `build` folder.

The iPhone and iPad app needs iOS 26.1 or later and Xcode 26 or later. Open `iOS/Disque.xcodeproj` in Xcode, pick your team under Signing & Capabilities, and run it on your device. To try it in the iOS Simulator from the command line:

```bash
scripts/run-ios.sh
```

<details>
<summary>Notes for development</summary>

- `swift build` makes a debug build. `.build/debug/Disque --dump-metadata <folder>` prints what Disque reads from your files.
- With only the Command Line Tools installed, the macOS 27 SDK can't build the SwiftUI parts. `scripts/build-app.sh` switches to the newest macOS 26 SDK by itself. For a manual build, set it yourself: `SDKROOT=$(xcode-select -p)/SDKs/MacOSX26.5.sdk swift build`.
- `swift test` runs the tests in `Tests/DisqueTests`. With only the Command Line Tools, also set the SDK as above and point the compiler at the testing macros: `swift test -Xswiftc -plugin-path -Xswiftc $(xcode-select -p)/usr/lib/swift/host/plugins/testing`.
- The app icon comes from `swift scripts/make-icon.swift` (Mac) and `swift scripts/make-icon.swift ios` (iPhone and iPad).
- The simulator starts without music. `swift scripts/make-demo-library.swift <folder>` makes a small tagged library of test tones; copy it into the app with `cp -R <folder>/* "$(xcrun simctl get_app_container booted app.disque.Disque data)/Documents/"` and reopen Disque.
- Both apps compile the code in `Sources/Shared`: the library, tag reading, playback, artwork and colors. `Sources/Disque` is the Mac app (built by `Package.swift`) and `iOS/Disque` is the iOS app (built by `iOS/Disque.xcodeproj`). Shared code marks platform differences with `#if os(iOS)` / `#if os(macOS)`.
- The tests cover the shared code; run them with `swift test` as above.

</details>
