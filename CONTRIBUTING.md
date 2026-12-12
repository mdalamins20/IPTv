# Contributing to iptv

Thank you for your interest in contributing to **iptv**.

## Core principles

1. **No accounts, ads, analytics, or telemetry.** Pull requests introducing tracking, crash reporters, or login flows will not be accepted.
2. **One codebase, one UI system.** Keep behaviour identical across Android, iOS, macOS, Linux, and Windows while adapting layout through `ScreenSize`.
3. **Follow the spec and UI rules.** Read `AGENTS.md` and `.claude/skills/flutter-iptv-ui/SKILL.md` before changing behaviour or UI.

## Development workflow

1. Fork and clone the repository.
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Make focused, minimal changes (keep files under 300 lines and widgets under 200 lines).
4. Keep all user-visible strings in `lib/core/strings.dart` and all color tokens in `lib/core/theme/tokens.dart`.
5. Run formatting, static analysis, and all tests before opening a pull request:
   ```bash
   dart format lib test
   flutter analyze
   flutter test
   ```

## Commit style

Use semantic commit messages:

- `feat(scope): short summary`
- `fix(scope): short summary`
- `refactor(scope): short summary`
- `test(scope): short summary`
- `docs: short summary`
- `chore(scope): short summary`
