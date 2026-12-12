# iptv — Project Spec for AI Agents

> Read this file fully before writing code. It is the source of truth.
> UI rules live in `.claude/skills/flutter-iptv-ui/SKILL.md` — read that before touching any widget.

## 1. What we are building

**iptv** is a free, open-source live TV player written in Flutter.
It ships with one `.m3u` playlist bundled inside the app. The app reads that file, shows the channels in a fast, clean interface, and plays them. That is the whole product.

Platforms: **Android, iOS, macOS, Linux** (Windows is a bonus if it costs nothing).

### Non-negotiables

1. **No login, no accounts, no sign-up.** Ever.
2. **No ads, analytics, crash reporters, or telemetry.** No network calls except fetching channel logos and the streams themselves.
3. **Playlist is bundled** at `assets/playlists/channels.m3u`. The app must work from that file alone. Swapping the file and rebuilding is how the playlist is updated.
4. **Fast.** Cold start to first usable frame under 1 second on a mid-range phone. 60 fps scrolling with 10,000 channels. See §8.
5. **One codebase, one UI system.** Same app on phone, tablet, and desktop; layout adapts, behaviour does not fork.
6. **Open source.** MIT license, clean README, no secrets, no proprietary SDKs.

## 2. Tech stack

| Concern | Choice | Why |
|---|---|---|
| Framework | Flutter (stable channel), Dart 3, sound null safety | Single codebase for all targets |
| Playback | `media_kit`, `media_kit_video`, `media_kit_libs_video` | libmpv-based; handles HLS/TS well on all four platforms. `video_player` has no Linux/macOS desktop support, so do not use it |
| State | `flutter_riverpod` | Small, testable, no codegen needed |
| Routing | `go_router` | Declarative, desktop-friendly |
| Storage | `shared_preferences` | Favorites, recents, theme mode. Nothing heavier is needed |
| Images | `cached_network_image` | Channel logos, with memory + disk cache |
| Desktop window | `window_manager` | Minimum size, title |
| Keep awake | `wakelock_plus` | Screen must not sleep during playback |
| Lints | `flutter_lints` | |

Install with `flutter pub add <name>` so versions resolve to the latest compatible. Do not add any other dependency without a one-line justification in the PR/commit message. No codegen (`freezed`, `json_serializable`, `build_runner`): plain immutable Dart classes.

Fonts are **bundled**, never fetched at runtime (do not use `google_fonts`): IBM Plex Sans and Noto Sans Bengali (both OFL licensed). See the UI skill.

## 3. Project structure

```
iptv/
├─ AGENTS.md
├─ README.md   LICENSE (MIT)   CONTRIBUTING.md
├─ assets/
│  ├─ playlists/channels.m3u
│  └─ fonts/…
├─ lib/
│  ├─ main.dart                 # init MediaKit, window, ProviderScope
│  ├─ app.dart                  # MaterialApp.router, themes
│  ├─ core/
│  │  ├─ theme/                 # tokens, color schemes, text theme
│  │  ├─ layout/                # breakpoints, adaptive shell
│  │  └─ widgets/               # shimmer, empty state, error state, tally dot
│  ├─ data/
│  │  ├─ channel.dart           # model
│  │  ├─ m3u_parser.dart        # pure function, no Flutter imports
│  │  ├─ playlist_repository.dart
│  │  └─ prefs_repository.dart
│  └─ features/
│     ├─ channels/              # grid, chips, search, continue-watching
│     ├─ favorites/
│     ├─ player/                # player screen, controls, shortcuts
│     └─ settings/
└─ test/
   ├─ m3u_parser_test.dart
   └─ …
```

Rules: feature-first folders; widgets under 200 lines, files under 300; no business logic inside `build()`; `const` constructors everywhere they compile.

## 4. Data model

```dart
class Channel {
  const Channel({
    required this.id,        // stable id, see below
    required this.number,    // channel number shown in the UI
    required this.name,
    required this.url,
    this.logo,
    this.group = 'Other',
    this.headers = const {}, // from #EXTVLCOPT lines
  });
  final String id;
  final int number;
  final String name;
  final String url;
  final String? logo;
  final String group;
  final Map<String, String> headers;
}
```

- `id`: `tvg-id` if present and unique, otherwise a **FNV-1a hash of the URL** as a hex string. Do not use `String.hashCode` (it is not stable across runs or SDK versions, and favorites are persisted by id).
- `number`: the `tvg-chno` attribute if present, otherwise playlist order starting at 1.

## 5. M3U parsing

Format the parser must support:

```
#EXTM3U
#EXTINF:-1 tvg-id="x" tvg-name="X" tvg-logo="https://…/x.png" group-title="News",Channel Name
#EXTVLCOPT:http-user-agent=Mozilla/5.0
#EXTVLCOPT:http-referrer=https://example.com/
https://example.com/live/x.m3u8
```

Reference implementation (adapt, keep it a pure function in `lib/data/m3u_parser.dart`):

```dart
import 'dart:convert';

final _attr = RegExp(r'([\w-]+)="([^"]*)"');

List<Channel> parseM3u(String raw) {
  final out = <Channel>[];
  var attrs = <String, String>{};
  var title = '';
  var headers = <String, String>{};

  for (final line in const LineSplitter().convert(raw)) {
    final l = line.trim();
    if (l.isEmpty) continue;

    if (l.startsWith('#EXTINF')) {
      attrs = {for (final m in _attr.allMatches(l)) m[1]!.toLowerCase(): m[2]!};
      final comma = l.lastIndexOf(',');
      title = comma >= 0 ? l.substring(comma + 1).trim() : '';
    } else if (l.startsWith('#EXTVLCOPT:')) {
      final kv = l.substring(11);
      final eq = kv.indexOf('=');
      if (eq > 0) {
        final key = kv.substring(0, eq).toLowerCase();
        final val = kv.substring(eq + 1);
        if (key == 'http-user-agent') headers['User-Agent'] = val;
        if (key == 'http-referrer') headers['Referer'] = val;
      }
    } else if (!l.startsWith('#')) {
      final name = title.isNotEmpty ? title : (attrs['tvg-name'] ?? l);
      out.add(Channel(
        id: attrs['tvg-id']?.isNotEmpty == true ? attrs['tvg-id']! : fnv1a(l),
        number: int.tryParse(attrs['tvg-chno'] ?? '') ?? out.length + 1,
        name: name,
        url: l,
        logo: attrs['tvg-logo']?.isNotEmpty == true ? attrs['tvg-logo'] : null,
        group: attrs['group-title']?.isNotEmpty == true ? attrs['group-title']! : 'Other',
        headers: headers,
      ));
      attrs = {}; title = ''; headers = {};
    }
  }
  return _dedupeIds(out); // if two channels share an id, suffix the later ones
}
```

Requirements:
- Run it off the UI thread: `Isolate.run(() => parseM3u(raw))`. `rootBundle.loadString` stays on the main isolate.
- Handle CRLF, blank lines, BOM, missing logo, missing group, duplicate `tvg-id`, Bengali/Unicode names, and unknown `#` directives (ignore).
- Pass `headers` to playback: `Media(url, httpHeaders: channel.headers)`.
- Build derived data **once** after parsing: `groups` (ordered, with counts), `byId` map, and a lowercase `searchKey` per channel. Never recompute these inside widgets.

## 6. State and persistence

Providers (Riverpod):
- `playlistProvider` — `AsyncNotifier` that loads + parses the asset once.
- `selectedGroupProvider`, `searchQueryProvider` (debounced 200 ms).
- `filteredChannelsProvider` — derived; uses precomputed `searchKey`.
- `favoritesProvider`, `recentsProvider` (max 20, most recent first), `themeModeProvider` — backed by `shared_preferences`, written on change.
- `playerControllerProvider` — owns the **single** `Player` and `VideoController`.

## 7. Features

**Channels screen:** top bar with search; horizontal group chips ("All" first, then groups in playlist order); responsive channel grid; "Continue watching" row when recents exist; skeleton placeholders while parsing.
**Favorites:** same grid filtered to favorites; empty state with direction.
**Player:** full-screen route. See §7.1.
**Settings:** theme (system / light / dark), clear favorites, clear recents, about (version, license, open-source licenses page, disclaimer). Nothing else.

### 7.1 Player spec

- One `Player` for the whole app. Switching channel = `player.open(Media(url, httpHeaders: …))`. Never recreate the player per channel.
- Controls overlay auto-hides after 3 s of no input, returns on tap/move/key. Contents: back, channel name + live dot, previous/next channel, play/pause, volume (desktop), fullscreen (desktop), channel list panel.
- Channel list: side panel on wide screens, bottom sheet on phones. Current channel highlighted and scrolled into view.
- Buffering indicator only after 400 ms of stalling (no flicker). On error: clear message and **Retry** + **Next channel**; auto-retry up to 3 times with 1 s / 2 s / 4 s backoff before showing the error.
- Mobile: tap toggles controls; vertical swipe on the right half = volume, left half = brightness is optional (skip unless time remains); fullscreen player locks to landscape and uses immersive mode, restoring on exit.
- Desktop keyboard: `Space` play/pause, `F` fullscreen, `Esc` leave fullscreen / back, `↑` `↓` or `PageUp` `PageDown` change channel, `M` mute, `←` `→` volume, digits jump to a channel number (show the typed number for 1.5 s, then tune), `Ctrl/Cmd+K` focus search on the channels screen. Double-click toggles fullscreen.
- Keep the screen awake while playing (`wakelock_plus`), release on leave.
- Save the channel to recents when playback actually starts, not on tap.

## 8. Performance budget (treat as acceptance tests)

- Parse 10,000 entries in under 300 ms in release mode, off the UI thread.
- Grid built with `SliverGrid` + `SliverChildBuilderDelegate` (or `GridView.builder`); stable `ValueKey(channel.id)`; no `shrinkWrap`, no nested scrollables with unbounded height.
- Each card watches only what it needs (`ref.watch(provider.select(...))`). Toggling a favorite must rebuild one card, not the grid.
- Logos: `memCacheWidth` ≈ 2× displayed width, short fade-in, placeholder = initials tile. Set `PaintingBinding.instance.imageCache.maximumSizeBytes` to about 100 MB.
- `RepaintBoundary` around cards only if the profiler shows it helps.
- No `Opacity` widgets on scrolling content; use `FadeTransition`/`AnimatedOpacity` or color alpha.
- Verify with `flutter run --profile` and DevTools: no jank frames while flinging the grid.

## 9. Platform setup (the part that usually breaks)

**All:** `await MediaKit.ensureInitialized();` in `main()` before `runApp`.

**Android:** add `<uses-permission android:name="android.permission.INTERNET"/>` to `android/app/src/main/AndroidManifest.xml` (release builds do not get it from the debug manifest) and `android:usesCleartextTraffic="true"` on `<application>`, because many streams are plain `http://`. Set `minSdk` to what `media_kit` documents.

**iOS:** in `ios/Runner/Info.plist` add `NSAppTransportSecurity` → `NSAllowsArbitraryLoads` = true. Set the Podfile platform to the minimum `media_kit` documents. Add background audio only if asked.

**macOS:** in both `macos/Runner/DebugProfile.entitlements` and `Release.entitlements` set `com.apple.security.network.client` = true. Set the Podfile platform to the minimum `media_kit` documents.

**Linux:** needs libmpv on the build machine and on user machines: `sudo apt install libmpv-dev mpv`. Mention it in the README.

**Desktop window:** minimum size 480 × 640, default 1200 × 760, title "iptv".

## 10. Phases

Work one phase at a time. At the end of each phase: run `flutter analyze` (zero issues) and `flutter test` (all green), commit with a clear message, report in at most 5 lines, then wait.

| # | Phase | Done when |
|---|---|---|
| 0 | **Bootstrap.** `flutter create --org com.example --project-name iptv --platforms=android,ios,macos,linux .`, add dependencies, lints, folder structure, LICENSE (MIT), `.gitignore`, bundle fonts and playlist in `pubspec.yaml` | Empty app launches on Linux/macOS and Android |
| 1 | **Data.** `Channel`, `parseM3u`, repository, derived indexes, unit tests (basic, no logo, no group, headers, CRLF, BOM, duplicate ids, Bengali names, 10k-entry speed test) | Tests pass, parse budget met |
| 2 | **Theme and shell.** Tokens, light/dark themes, adaptive shell (bottom bar / rail / sidebar), router, shimmer, empty and error widgets | Shell looks right at 360, 800, and 1400 px wide |
| 3 | **Channels.** Chips, search, grid, favorites, recents, continue-watching row | Smooth scroll at 10k channels; search feels instant |
| 4 | **Player.** media_kit integration, controls, shortcuts, retry logic, channel panel | Plays a stream on all four platforms |
| 5 | **Settings and about.** Theme mode, clear data, licenses page, disclaimer | No login or account UI anywhere |
| 6 | **Platform polish.** Permissions per §9, app icon (`flutter_launcher_icons`), native splash, profile-mode performance pass, text-scale and keyboard-focus pass | Checklist in the UI skill passes |
| 7 | **Open-source ready.** README (what it is, screenshots placeholder, build steps per OS, how to swap the playlist, disclaimer), CONTRIBUTING, GitHub Actions workflow building Android APK, Linux, macOS, and iOS (no codesign) | CI is green |

## 11. Code rules

- `flutter analyze` clean, `dart format` applied, no `print` (use `debugPrint` behind `kDebugMode`).
- No `dynamic`, no `!` on values that can really be null, no `setState` in feature screens (Riverpod instead) except small local animation state such as hover.
- Every user-visible string is in one place (`lib/core/strings.dart`) in plain English, sentence case.
- Small commits, one phase each. Do not refactor untouched code.
- When unsure, choose the simpler option, state the assumption in one line, and continue.

## 12. Definition of done

- Fresh clone → `flutter pub get` → `flutter run -d <any of the four platforms>` works.
- Opens straight into the channel grid. No login, no onboarding.
- All items in the UI skill's final checklist pass.
- README explains how to replace `assets/playlists/channels.m3u`.

## 13. Content disclaimer (put in README and the About screen)

iptv is a player. It ships no content of its own and is not affiliated with any channel. Only bundle playlists you have the right to distribute, such as free-to-air or officially public streams. Responsibility for the playlist content lies with whoever builds and publishes the app. Note that app stores can reject apps that bundle streams they cannot verify.
