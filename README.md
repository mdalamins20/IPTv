# iptv

A free, open-source live TV player built with Flutter for **Android, iOS, macOS, Linux, and Windows** from a single codebase.

- **No login, no accounts, no sign-up.** Opens directly into the channel grid.
- **No ads, no analytics, no telemetry.** Network traffic is strictly limited to loading channel logos and playing streams.
- **Fast.** Parses 10,000-channel M3U playlists off the UI thread in under 300 ms and scrolls smoothly at 60/120 fps.
- **Control-room UI.** Ink-blue light/dark themes, bundled IBM Plex Sans + Noto Sans Bengali fonts, tabular channel numbers, and a live broadcast tally dot.

## Screenshots

| Desktop (Dark) | Desktop (Light) | Mobile & Player |
| --- | --- | --- |
| _Add screenshot here_ | _Add screenshot here_ | _Add screenshot here_ |

## Quick start

```bash
flutter pub get
flutter run
```

### Linux prerequisites

Linux builds and user machines require `libmpv`:

```bash
sudo apt install libmpv-dev mpv libgtk-3-dev
```

## Playlist & live auto-update

The app bundles an offline-ready Bangladesh, Pakistan & India playlist at `assets/playlists/channels.m3u` for instant startup (<1 s) with zero network blocking, and automatically refreshes channels in the background from the open-source `iptv-org` live feeds (preserving bundled channels and caching locally for offline use):

- Bangladesh: `https://iptv-org.github.io/iptv/countries/bd.m3u`
- Bengali: `https://iptv-org.github.io/iptv/languages/ben.m3u`
- Pakistan: `https://iptv-org.github.io/iptv/countries/pk.m3u`
- India: `https://iptv-org.github.io/iptv/countries/in.m3u`

You can also trigger a manual sync anytime from **Settings → Refresh playlist**, or swap `assets/playlists/channels.m3u` and rebuild to customize the bundled fallback.

Supported M3U format:

```m3u
#EXTM3U
#EXTINF:-1 tvg-id="unique.id" tvg-chno="12" tvg-logo="https://example.com/logo.png" group-title="News",Channel Name
#EXTVLCOPT:http-user-agent=Mozilla/5.0
#EXTVLCOPT:http-referrer=https://example.com/
https://example.com/live/stream.m3u8
```

Supported features:
- `tvg-id`, `tvg-name`, `tvg-logo`, `tvg-chno`, `group-title`
- `#EXTVLCOPT:http-user-agent` and `#EXTVLCOPT:http-referrer` passed directly to playback headers
- UTF-8 BOM, CRLF/LF line endings, duplicate `tvg-id` deduplication, and Bengali/Unicode channel names

## Keyboard shortcuts

### Channels screen

| Shortcut | Action |
| --- | --- |
| `Ctrl+K` / `Cmd+K` | Focus channel search |
| `Tab` / Arrow keys | Navigate cards, chips, and controls |
| `Enter` / `Space` | Open selected channel |

### Player screen

| Shortcut | Action |
| --- | --- |
| `Space` | Play / Pause |
| `F` or Double-click | Toggle fullscreen |
| `P` or Swipe down (center) | Toggle Picture-in-Picture (PiP) |
| `A` | Cycle aspect ratio (`Contain`, `Fill`, `16:9`, `4:3`, `Stretch`) |
| `R` | Open on-screen Channel Remote |
| `C` | Toggle channel list |
| `S` | Subtitles |
| `Q` | Video quality & brightness |
| `H` / `?` | Show keyboard shortcuts |
| `Esc` | Exit PiP, exit fullscreen, close channel panel, or go back |
| `↑` / `PageUp` | Previous channel |
| `↓` / `PageDown` | Next channel |
| `M` | Mute / Unmute |
| `←` / `→` | Volume down / up |
| `0`–`9` | Jump to channel number (tunes after 1.5 s) |

## Building for release

```bash
# Android APK (split per ABI)
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols

# Linux
flutter build linux --release

# macOS
flutter build macos --release

# iOS (unsigned archive)
flutter build ios --release --no-codesign

# Windows
flutter build windows --release
```

## Automatic versioned releases & in-app updates

Every push to `main` (or manual **Run workflow** trigger) automatically builds and publishes a **GitHub Release** with a date-based version (`YYYY.MM.DD+N`, Asia/Dhaka timezone):

- First build of the day: `2026.12.13+1` (tag `v2026.12.13+1`)
- Subsequent builds on the same day: `2026.12.13+2`, `2026.12.13+3`, …
- Next day resets automatically to `2026.12.14+1`

Release artifacts for **Android APKs (64-bit `arm64-v8a`, 32-bit `armeabi-v7a`, `x86_64`), Windows Installer (`-windows-x64-setup.exe` via Inno Setup), Linux Installer (`.deb`), macOS Installer (`.dmg`), and iOS (unsigned `.ipa`)** are published directly to [GitHub Releases](https://github.com/mdalamins20/IPTv/releases). Release builds check GitHub Releases automatically and download + install updates in-app.

> **Android seamless in-place updates:** Add `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, and `ANDROID_KEY_PASSWORD` under **GitHub → Settings → Secrets and variables → Actions** so every release APK is signed with the same certificate. Local builds read `android/key.properties` (gitignored).

### Building the Windows installer locally

Install [Inno Setup 6](https://jrsoftware.org/isdl.php) (`winget install JRSoftware.InnoSetup`) and run:

```powershell
.\windows\installer\build_installer.ps1
```

## Testing & verification

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

## Content disclaimer

iptv is a player. It ships no content of its own and is not affiliated with any channel. Only bundle playlists you have the right to distribute, such as free-to-air or officially public streams. Responsibility for the playlist content lies with whoever builds and publishes the app. Note that app stores can reject apps that bundle streams they cannot verify.

## License

Licensed under the [MIT License](LICENSE). Bundled fonts (**IBM Plex Sans** and **Noto Sans Bengali**) are licensed under the SIL Open Font License (OFL).
