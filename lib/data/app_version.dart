/// Build version passed via `--dart-define=APP_VERSION=YYYY.MM.DD+N` in CI.
const String kCurrentAppVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: '2026.12.13+1',
);

/// Comparable date-based (or semver) version like `2026.12.13+2` or `v2026.12.13+1`.
class AppVersion implements Comparable<AppVersion> {
  const AppVersion({
    required this.major,
    required this.minor,
    required this.patch,
    this.build = 1,
    required this.raw,
  });

  final int major;
  final int minor;
  final int patch;
  final int build;
  final String raw;

  static final _pattern = RegExp(
    r'^v?(\d+)\.(\d+)\.(\d+)(?:[+\-.](\d+))?',
    caseSensitive: false,
  );

  static AppVersion? tryParse(String input) {
    final trimmed = input.trim();
    final match = _pattern.firstMatch(trimmed);
    if (match == null) return null;

    final major = int.tryParse(match.group(1) ?? '');
    final minor = int.tryParse(match.group(2) ?? '');
    final patch = int.tryParse(match.group(3) ?? '');
    final build = match.group(4) != null ? int.tryParse(match.group(4)!) : 1;
    if (major == null || minor == null || patch == null || build == null) {
      return null;
    }

    final display = trimmed.startsWith('v') || trimmed.startsWith('V')
        ? trimmed.substring(1)
        : trimmed;
    return AppVersion(
      major: major,
      minor: minor,
      patch: patch,
      build: build,
      raw: display,
    );
  }

  bool isNewerThan(AppVersion other) => compareTo(other) > 0;

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);
    return build.compareTo(other.build);
  }

  @override
  bool operator ==(Object other) =>
      other is AppVersion &&
      major == other.major &&
      minor == other.minor &&
      patch == other.patch &&
      build == other.build;

  @override
  int get hashCode => Object.hash(major, minor, patch, build);

  @override
  String toString() => raw;
}
