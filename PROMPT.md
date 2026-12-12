# iptv — Prompt Guide for Your AI Agent

Works with Claude Code, Cursor, Codex, Copilot agent mode, or any coding agent that can run shell commands.

## Setup (2 minutes)

1. Make an empty folder `iptv/` and open it in your agent.
2. Copy the kit files in:
   - `AGENTS.md` → project root. For Claude Code, also create `CLAUDE.md` containing one line: `@AGENTS.md`
   - `SKILL.md` → `.claude/skills/flutter-iptv-ui/SKILL.md` (other agents: any folder they read rules from, and mention the path in the prompt)
3. Put your playlist at `assets/playlists/channels.m3u`.
4. Install Flutter (stable) and, for Linux, `sudo apt install libmpv-dev mpv`.
5. Paste the **Master prompt** below, then drive the build with the **Phase prompts**.

## Master prompt (paste first)

```
You are a senior Flutter engineer and product designer. Build an open-source IPTV
player app called "iptv".

Before writing any code, read:
1. AGENTS.md — the full spec (stack, architecture, M3U parser, phases, rules).
2. .claude/skills/flutter-iptv-ui/SKILL.md — the UI rules (design direction,
   tokens, components, motion, checklist).
Follow both strictly. If they conflict, AGENTS.md wins on behaviour and the
skill wins on visuals.

The product, in short:
- Flutter app for Android, iOS, macOS and Linux from one codebase.
- Free, no login, no ads, no analytics, no accounts of any kind.
- The .m3u playlist is bundled at assets/playlists/channels.m3u. The app reads
  it, shows the channels in a super fast, clean interface, and plays them with
  media_kit.
- Fully open source (MIT).

How to work:
- Do Phase 0 now, then stop. I will say "next" for each following phase.
- After each phase run `flutter analyze` and `flutter test`, fix everything,
  commit, and report in at most 5 lines: what you built, what you verified,
  anything I must do manually.
- If something is ambiguous, choose the simplest option that fits the spec,
  state the assumption in one line, and continue. Ask at most one question at
  a time, and only when you are truly blocked.
- Do not add dependencies beyond AGENTS.md without a one-line reason.
- Never add login, tracking, or ads, even as "optional".
```

## Phase prompts (send one at a time)

**Phase 1: data**
```
next — Phase 1. Implement Channel, parseM3u (pure function, runs in an isolate),
the playlist repository with derived indexes (groups with counts, byId, searchKey),
and unit tests: basic entry, no logo, no group, EXTVLCOPT headers, CRLF, BOM,
duplicate tvg-id, Bengali names, and a 10,000-entry speed test (<300 ms release).
```

**Phase 2: theme and shell**
```
next — Phase 2. Build the design tokens, light and dark themes, bundled fonts, and
the adaptive shell (bottom bar / rail / sidebar), router, shimmer skeleton, empty
and error widgets. Follow the skill exactly: ink-blue palette, signal accent,
tally dot only for live, no shadows, no gradients except the player scrim.
Show me the shell at 360, 800 and 1400 px wide (screenshots or golden tests).
```

**Phase 3: channels**
```
next — Phase 3. Build the channels screen: search (200 ms debounce, Ctrl/Cmd+K),
group chips (sidebar on wide screens), responsive grid with ChannelCard exactly as
in the skill, favorites, recents, and the Continue watching row. A favorite toggle
must rebuild one card only. Profile with 10,000 channels and report frame times.
```

**Phase 4: player**
```
next — Phase 4. Build the player with media_kit: single Player instance, controls
overlay with auto-hide, channel panel (side panel on wide, bottom sheet on phones),
desktop keyboard shortcuts including digit jump, retry with backoff (1s/2s/4s),
buffering bar after 400 ms, wakelock, landscape + immersive on mobile fullscreen.
Pass EXTVLCOPT headers to Media(httpHeaders). Record recents when playback starts.
```

**Phase 5–6: settings and platform polish**
```
next — Phase 5 and 6. Settings (theme mode, clear favorites, clear recents, about,
licenses, disclaimer). Then platform config exactly as AGENTS.md §9: Android INTERNET
+ cleartext, iOS ATS, macOS network entitlement in both files, Linux libmpv note,
desktop window size. Add app icon and native splash. Run the full checklist at the
bottom of SKILL.md and fix every failing item.
```

**Phase 7: open source**
```
next — Phase 7. Write README (what it is, build steps per OS, how to replace the
playlist, keyboard shortcuts, disclaimer), CONTRIBUTING, and a GitHub Actions workflow
that builds the Android APK, Linux, macOS and iOS (no codesign). Make sure a fresh
clone builds with only `flutter pub get` and `flutter run`.
```

## Handy follow-up prompts

**Fix a bug**
```
Bug: <what happens>. Expected: <what should happen>. Platform: <android/ios/macos/linux>.
Find the root cause first and explain it in 2 lines, then fix it with the smallest
change, and add a test if it is testable.
```

**Polish the UI**
```
Review <screen> against SKILL.md sections 1, 4, 8 and 9. List every deviation, then
fix them. Do not add new decoration. Show before/after screenshots.
```

**Speed pass**
```
Run the app in --profile mode with the 10,000-channel playlist. Use DevTools to find
jank frames while flinging the grid and while typing in search. Fix the top three
causes, and report frame times before and after.
```

**Playlist swap**
```
I replaced assets/playlists/channels.m3u. Re-run the parser tests against it, list
any entries that were skipped or look malformed, and fix the parser if it is at fault.
```

## Tips for good results

- Keep one phase per agent session or commit. Small steps beat one giant prompt.
- If the agent starts adding things you did not ask for (login, onboarding, analytics), reply: "Out of scope. Remove it and re-read AGENTS.md §1."
- Test on a real Android phone and one desktop early (Phase 4). Streaming problems show up on devices, not in analyzers.
- Many free streams are `http://` and some need a specific user agent or referrer. That is what the `#EXTVLCOPT` handling is for.
