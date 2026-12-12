---
name: flutter-iptv-ui
description: Design and build the UI of the "iptv" Flutter app (live TV player for Android, iOS, macOS, Linux). Use whenever creating or changing any screen, widget, theme, layout, animation, or empty/error state in this project, and when reviewing UI for speed, polish, and accessibility.
---

# Flutter IPTV UI Skill

Install at `.claude/skills/flutter-iptv-ui/SKILL.md` (or any folder your agent reads skills/rules from). Read it fully before touching UI code.

## 1. Design direction: "control room"

**Subject.** A live TV player. Its world is broadcast: channel numbers, the red tally light that says *on air*, a wall of monitors in a control room.
**Audience.** Someone who wants to flip through channels quickly, on a phone in one hand or on a desktop with a keyboard.
**Primary job.** Get from launch to picture in two actions, then switch channels without friction.

**Concept.** The interface is a quiet, cool, ink-blue room. Channel logos are the only colour. Two things carry the personality and nothing else does:

1. **The channel number.** Every channel shows its number in tabular figures, like a remote control, and on desktop you can type digits to jump. It is real information, not decoration.
2. **The tally dot.** A small red dot marks what is on air. It appears on the playing channel and in the player header, and it pulses gently. It is the only warm colour in the UI and the only motion that runs without being triggered.

Spend boldness there. Everything else stays disciplined and flat.

### Palette (named, with roles)

| Token | Dark | Light | Role |
|---|---|---|---|
| `ink` (background) | `#0D1220` | `#F4F6FB` | Scaffold |
| `panel` (surface) | `#141B2E` | `#FFFFFF` | Cards, bars |
| `raised` | `#1C2540` | `#E9EDF6` | Hover, chips, inputs |
| `line` | `#2B3656` | `#D5DBEA` | 1 px borders |
| `text` / `muted` | `#E9EDF7` / `#8C97B5` | `#121829` / `#5B6683` | Text |
| `signal` (accent) | `#7C9CFF` | `#3F5FE0` | Selection, focus, primary actions |
| `tally` (live) | `#FF3B4E` | `#E5253A` | Live dot only |

Rules: no gradients as decoration, no pure black, no drop shadows (depth comes from tonal steps and 1 px lines; the only gradient allowed is the dark scrim behind player controls). Accent is used for the selected chip, focus ring, active nav item, and primary button. Nothing else.

### Type

One family: **IBM Plex Sans** (400, 500, 600), bundled. **Noto Sans Bengali** as fallback so Bengali channel names render cleanly. Use tabular figures for channel numbers (`FontFeature.tabularFigures()`).

| Style | Size / line | Weight | Use |
|---|---|---|---|
| title | 22 / 28 | 600 | Screen titles |
| section | 16 / 22 | 600 | Row headings |
| body | 14 / 20 | 400 | Names, list text |
| meta | 12 / 16 | 400, `muted` | Group name, helper text |
| number | 12 / 16 | 500, tabular | Channel numbers |

Sentence case everywhere. No all-caps labels, no tracked-out eyebrows, no middle-dot meta strings, no arrows appended to button text.

### Shape

Radii follow hierarchy, not one value everywhere: cards 12, search field 12, bottom sheets 20 (top corners), chips fully round, player buttons circular. Spacing on a 4 px grid: 4, 8, 12, 16, 24, 32.

## 2. Theme tokens (copy as the starting point)

```dart
// lib/core/theme/tokens.dart
import 'package:flutter/material.dart';

abstract final class Tally {
  static const live = Color(0xFFFF3B4E);
  static const liveLight = Color(0xFFE5253A);
}

const darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFF7C9CFF),
  onPrimary: Color(0xFF0D1220),
  secondary: Color(0xFF7C9CFF),
  onSecondary: Color(0xFF0D1220),
  error: Color(0xFFFF3B4E),
  onError: Colors.white,
  surface: Color(0xFF141B2E),
  onSurface: Color(0xFFE9EDF7),
  onSurfaceVariant: Color(0xFF8C97B5),
  surfaceContainerHigh: Color(0xFF1C2540),
  outlineVariant: Color(0xFF2B3656),
);

const lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF3F5FE0),
  onPrimary: Colors.white,
  secondary: Color(0xFF3F5FE0),
  onSecondary: Colors.white,
  error: Color(0xFFE5253A),
  onError: Colors.white,
  surface: Color(0xFFFFFFFF),
  onSurface: Color(0xFF121829),
  onSurfaceVariant: Color(0xFF5B6683),
  surfaceContainerHigh: Color(0xFFE9EDF6),
  outlineVariant: Color(0xFFD5DBEA),
);

ThemeData buildTheme(ColorScheme s) {
  final dark = s.brightness == Brightness.dark;
  return ThemeData(
    useMaterial3: true,
    colorScheme: s,
    scaffoldBackgroundColor: dark ? const Color(0xFF0D1220) : const Color(0xFFF4F6FB),
    fontFamily: 'IBMPlexSans',
    fontFamilyFallback: const ['NotoSansBengali'],
    dividerColor: s.outlineVariant,
    focusColor: s.primary.withValues(alpha: 0.24),
    hoverColor: s.surfaceContainerHigh,
  );
}
```

Define the text theme from the table above in the same folder. Wire `themeMode` from `themeModeProvider`.

## 3. Responsive layout

```dart
enum ScreenSize { compact, medium, expanded }
ScreenSize screenSizeOf(double w) =>
    w < 600 ? ScreenSize.compact : (w < 1024 ? ScreenSize.medium : ScreenSize.expanded);
```

| Size | Navigation | Grid | Notes |
|---|---|---|---|
| compact (< 600) | Bottom bar: Channels, Favorites, Settings | 2 columns | Search field in the top bar, chips scroll horizontally |
| medium (600–1023) | Navigation rail | 3–4 columns | |
| expanded (≥ 1024) | Left sidebar with groups listed vertically (with counts) replacing the chips | 5–8 columns | Content max width ~1600, centred |

Build the grid with `SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.15)` so columns adapt on their own. Always respect `SafeArea`; the player ignores it only in immersive fullscreen.

## 4. Components

### Channel card
Logo area on top (contain-fit, 16 px padding, on `raised`), then name (1 line, ellipsis) and group (meta). Top-left: channel number (e.g. `012`). Top-right: favorite heart (always visible on touch; on desktop shown on hover or when set). Playing channel: 1.5 px `signal` border and the tally dot next to the name. Hover (desktop): border becomes `signal`, scale 1.02, 140 ms ease-out. No shadows.

```dart
class ChannelCard extends StatefulWidget {
  const ChannelCard({
    super.key,
    required this.channel,
    required this.isPlaying,
    required this.isFavorite,
    required this.onTap,
    required this.onToggleFavorite,
  });
  final Channel channel;
  final bool isPlaying, isFavorite;
  final VoidCallback onTap, onToggleFavorite;

  @override
  State<ChannelCard> createState() => _ChannelCardState();
}

class _ChannelCardState extends State<ChannelCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final c = widget.channel;
    final highlighted = _hover || widget.isPlaying;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedScale(
        scale: _hover ? 1.02 : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: Semantics(
          button: true,
          label: 'Channel ${c.number}, ${c.name}',
          child: Material(
            color: s.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: highlighted ? s.primary : s.outlineVariant,
                width: widget.isPlaying ? 1.5 : 1,
              ),
            ),
            child: InkWell(
              onTap: widget.onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Stack(children: [
                      Positioned.fill(
                        child: ColoredBox(
                          color: s.surfaceContainerHigh,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: ChannelLogo(url: c.logo, name: c.name),
                          ),
                        ),
                      ),
                      Positioned(left: 8, top: 8, child: ChannelNumber(c.number)),
                      Positioned(
                        right: 4,
                        top: 4,
                        child: FavoriteButton(
                          active: widget.isFavorite,
                          onPressed: widget.onToggleFavorite,
                        ),
                      ),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                    child: Row(children: [
                      if (widget.isPlaying) const TallyDot(),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text(c.group,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
```

`ChannelLogo` uses `CachedNetworkImage(fit: BoxFit.contain, memCacheWidth: 240, fadeInDuration: 120ms)`. Placeholder and error widget are the same: the channel's initials (first two letters, `muted`, 600 weight) centred on the tile. Never show a broken-image icon.

### Tally dot
8 px circle in `tally` colour. Opacity pulses 1.0 → 0.45 → 1.0 over 1.6 s, repeating. When `MediaQuery.of(context).disableAnimations` is true, render it static. One `AnimationController` per dot, and only the playing card and the player header ever show one.

### Group chips (compact and medium)
Pill chips on `raised`; selected = `signal` fill with `onPrimary` text. First chip "All". Horizontal list with 8 px gaps, 16 px side padding, 40 px tall. Selecting a chip scrolls the grid to the top (animated, 200 ms).

### Search
A 44 px high field on `raised`, 12 px radius, magnifier icon, clear button when not empty. Placeholder: "Search channels". Debounce 200 ms. On desktop, `Ctrl/Cmd+K` focuses it. When nothing matches, show the empty state: "No channels match “{query}”. Try a shorter name or pick another group."

### Continue watching row
Only when recents exist. Row heading "Continue watching", then up to 10 compact cards (logo + name) in a horizontal list, 150 px wide each. Hidden while searching.

### Player
- Video fills the screen on `#000`. Controls sit over it behind a top and bottom scrim (the one permitted gradient: black at 70% → transparent, 120 px).
- Top: circular back button, channel number, name, tally dot, group in meta style.
- Bottom: previous, play/pause (largest, 56 px), next; desktop adds a volume slider and fullscreen button; right side has a "Channels" button opening the list panel.
- Controls fade in 150 ms, fade out 250 ms, auto-hide after 3 s idle. Cursor hides with the controls on desktop.
- Digit-jump overlay: large number in the centre (`032`), fades after 1.5 s, then tunes.
- Buffering: a thin 2 px `signal` progress bar at the very top edge, shown only after 400 ms of stalling.

### Skeletons, empty, error
- **Loading:** a grid of card-shaped skeletons with one shared shimmer (`raised` ↔ `line`, 1.2 s sweep). Never a lone centred spinner for the playlist.
- **Empty favorites:** heart icon, "No favorites yet", body "Tap the heart on any channel to keep it here." (one action: "Browse channels").
- **Playlist could not be read** (should be rare, the file is bundled): "The playlist file couldn't be read." plus "Try again". Show the technical reason in `meta` style under it.
- **Stream error:** "This channel isn't responding." Buttons: "Retry" and "Next channel". Errors never apologise and never say "Something went wrong".

### Copy rules
Active voice, sentence case, one name per action. If the button says "Add to favorites", the confirmation says "Added to favorites". Use the user's words: "channel", "favorites", "group", not "stream" or "playlist entry".

## 5. Motion

- User-triggered only, except the tally pulse.
- Durations 120–250 ms, `Curves.easeOutCubic`. Page changes: short fade (no slide-in on every route).
- No entrance animations on grid items, no staggered reveals, no parallax.
- Respect `MediaQuery.disableAnimations` (reduce to instant or a plain fade).

## 6. Input and platform behaviour

- **Touch:** minimum 48 × 48 dp targets; light haptic (`HapticFeedback.selectionClick`) on favorite toggle and channel change.
- **Mouse:** hover states on all interactive items, pointer cursor, scroll wheel works everywhere, double-click on video = fullscreen.
- **Keyboard:** everything reachable with Tab; visible focus ring (2 px `signal`, 2 px offset) on cards, chips, buttons; Enter/Space activates; arrow keys move between grid items (`FocusTraversalGroup` with `ReadingOrderTraversalPolicy` or directional focus). Shortcuts as listed in AGENTS.md §7.1.
- **Safe areas:** use `SafeArea` and `MediaQuery.viewPadding`; notches and home indicators must never overlap controls.

## 7. Performance rules for UI code

1. Cards are `const`-friendly and receive plain values. Use `ref.watch(provider.select(...))` so a favorite toggle rebuilds one card.
2. `GridView.builder`/slivers only; stable `ValueKey(channel.id)`; never `shrinkWrap: true` on long lists.
3. Image decode size matches display size (`memCacheWidth`).
4. No `Opacity`, `ShaderMask`, or `BackdropFilter` over scrolling lists, and no blur effects anywhere in the app.
5. Heavy work (parse, filter of 10k items) happens once or off the UI thread; filtering uses the precomputed lowercase `searchKey`.
6. Profile in `--profile` mode before calling any phase done.

## 8. Accessibility

- Text contrast ≥ 4.5:1 (the palette above passes; keep it that way if you change anything).
- `Semantics` labels on cards ("Channel 12, BTV"), icon buttons (`tooltip` set), and the favorite toggle (`toggled: true/false`).
- Layout survives text scale 1.5 without overflow (use `Flexible`/ellipsis, test it).
- Never convey state by colour alone: the playing channel has the tally dot **and** the border; the selected chip has fill **and** a check or weight change.

## 9. Do not

- Purple/blue gradient backgrounds, glassmorphism, neon glow, floating blobs.
- One identical rounded card with the same soft shadow around everything.
- A mono font for data labels, all-caps eyebrow labels, spaced em-dash labels.
- Fade-and-slide entrance on every item, hover lift on every element.
- Icon-only controls without tooltips; centred spinners for loading; broken-image icons.
- Login, profile, upsell, rating-prompt, or "rate us" UI of any kind.

## 10. Final checklist (all must pass before the UI is "done")

- [ ] Looks right at 360, 600, 1024, and 1600 px wide, in light and dark.
- [ ] 10,000-channel playlist scrolls without jank in profile mode.
- [ ] Search results update within one frame budget after the 200 ms debounce.
- [ ] Tab/arrow/Enter navigation works end to end on desktop, with visible focus.
- [ ] Digit jump, Space, F, M, Esc, arrows work in the player.
- [ ] Bengali channel names render with correct shaping and no clipping.
- [ ] Reduced-motion setting removes the pulse and shortens transitions.
- [ ] Every empty, loading, and error state is designed and uses the copy rules.
- [ ] No hard-coded colours outside `tokens.dart`; no hard-coded strings outside `strings.dart`.
- [ ] `flutter analyze` is clean.
