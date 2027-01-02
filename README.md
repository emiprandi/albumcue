<p align="center">
  <img src="docs/icon.png" width="128" alt="AlbumCue icon">
</p>

<h1 align="center">AlbumCue</h1>

<p align="center">A tiny, dead-simple, album-first music player for the menu bar.</p>

I built AlbumCue for myself. I wanted a small, always-there way to play music
from my music server.  No playlists, no podcasts, or library management:
pick an album and it starts playing.

## Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/gallery.png" width="220" alt="Album grid"></td>
    <td align="center"><img src="docs/screenshots/player.png" width="220" alt="Player"></td>
    <td align="center"><img src="docs/screenshots/player-controls.png" width="220" alt="Player with controls on hover"></td>
  </tr>
  <tr>
    <td align="center"><sub>Album grid</sub></td>
    <td align="center"><sub>Player</sub></td>
    <td align="center"><sub>Player controls on hover</sub></td>
  </tr>
</table>

## What it does

- Full-bleed album art player: click to play/pause, swipe left/right to skip
  tracks, progress bar along the bottom, track info on hover.
- Talks to the Subsonic `/rest` API, so it works with
  Subsonic, Navidrome, Airsonic, Gonic, and friends.
- Settings are here: `~/Library/Application Support/AlbumCue/settings.json`
- Artwork is cached here: `~/Library/Caches/AlbumCue/`.
- No third-party dependencies — just SwiftUI, AVFoundation, and CryptoKit.

## Requirements

- macOS 26.0 or later
- Xcode command line tools (Swift 5.9+)
- A Subsonic-compatible server (e.g. [Navidrome](https://www.navidrome.org/), [Gonic](https://github.com/sentriz/gonic))

## Build

```sh
./build.sh            # app build → dist/AlbumCue.app
./build.sh --install  # also copy the app to /Applications
./build.sh --debug    # debug build
```
