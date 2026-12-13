import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'app_version.dart';

const String kGitHubRepo = 'mdalamins20/IPTv';
const String kGitHubLatestReleaseApi =
    'https://api.github.com/repos/$kGitHubRepo/releases/latest';
const String kGitHubLatestReleaseWeb =
    'https://github.com/$kGitHubRepo/releases/latest';
const Duration _kUpdateTimeout = Duration(seconds: 8);

class UpdateRelease {
  const UpdateRelease({
    required this.version,
    required this.tagName,
    required this.downloadUrl,
    required this.releasePageUrl,
    this.notes = '',
  });

  final AppVersion version;
  final String tagName;
  final String downloadUrl;
  final String releasePageUrl;
  final String notes;
}

class UpdateRepository {
  const UpdateRepository({
    this.httpClient,
    this.currentVersion = kCurrentAppVersion,
    this.enableAutoCheck = false,
  });

  final http.Client? httpClient;
  final String currentVersion;
  final bool enableAutoCheck;

  /// Checks GitHub Releases for a newer version. Returns the newer
  /// [UpdateRelease], or `null` if already up-to-date or unreachable.
  Future<UpdateRelease?> checkForUpdate({TargetPlatform? platform}) async {
    final current = AppVersion.tryParse(currentVersion);
    if (current == null) return null;

    final targetPlatform = platform ?? defaultTargetPlatform;
    final ownsClient = httpClient == null;
    final client = httpClient ?? http.Client();

    try {
      final release =
          await _fetchViaApi(client, targetPlatform) ??
          await _fetchViaRedirect(client);
      if (release == null) return null;
      return release.version.isNewerThan(current) ? release : null;
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Update check skipped: $error');
      }
      return null;
    } finally {
      if (ownsClient) client.close();
    }
  }

  Future<UpdateRelease?> _fetchViaApi(
    http.Client client,
    TargetPlatform platform,
  ) async {
    final response = await client
        .get(
          Uri.parse(kGitHubLatestReleaseApi),
          headers: const {
            'Accept': 'application/vnd.github+json',
            'User-Agent': 'iptv-updater',
          },
        )
        .timeout(_kUpdateTimeout);
    if (response.statusCode != 200) return null;

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, Object?>) return null;

    final tag = decoded['tag_name']?.toString() ?? '';
    final version = AppVersion.tryParse(tag);
    if (version == null) return null;

    final htmlUrl = decoded['html_url']?.toString() ?? kGitHubLatestReleaseWeb;
    final notes = decoded['body']?.toString().trim() ?? '';
    final assets = decoded['assets'];
    final assetUrl = _pickAssetUrl(assets, platform) ?? htmlUrl;

    return UpdateRelease(
      version: version,
      tagName: tag,
      downloadUrl: assetUrl,
      releasePageUrl: htmlUrl,
      notes: notes,
    );
  }

  /// Rate-limit-free fallback: inspects the redirect target of `/releases/latest`.
  Future<UpdateRelease?> _fetchViaRedirect(http.Client client) async {
    final request = http.Request('GET', Uri.parse(kGitHubLatestReleaseWeb))
      ..followRedirects = false
      ..headers['User-Agent'] = 'iptv-updater';
    final streamed = await client.send(request).timeout(_kUpdateTimeout);
    await streamed.stream.drain<void>();

    final location = streamed.headers['location'] ?? '';
    final tagMatch = RegExp(r'/releases/tag/([^/?#]+)').firstMatch(location);
    if (tagMatch == null) return null;

    final tag = Uri.decodeComponent(tagMatch.group(1)!);
    final version = AppVersion.tryParse(tag);
    if (version == null) return null;

    return UpdateRelease(
      version: version,
      tagName: tag,
      downloadUrl: location,
      releasePageUrl: location,
    );
  }

  String? _pickAssetUrl(Object? rawAssets, TargetPlatform platform) {
    if (rawAssets is! List<Object?>) return null;

    final suffixes = switch (platform) {
      TargetPlatform.android => const ['arm64-v8a.apk', '64bit.apk', '.apk'],
      TargetPlatform.iOS => const ['ios-unsigned.ipa', '.ipa'],
      TargetPlatform.windows => const ['windows-x64.zip', '.exe', '.msix'],
      TargetPlatform.linux => const ['linux-x64.tar.gz', '.AppImage'],
      TargetPlatform.macOS => const ['macos.zip', '.dmg'],
      _ => const <String>[],
    };

    for (final suffix in suffixes) {
      for (final item in rawAssets) {
        if (item is! Map<String, Object?>) continue;
        final name = (item['name']?.toString() ?? '').toLowerCase();
        final url = item['browser_download_url']?.toString() ?? '';
        if (url.isNotEmpty && name.endsWith(suffix.toLowerCase())) {
          return url;
        }
      }
    }
    return null;
  }
}

class UpdateCheckState {
  const UpdateCheckState({
    this.checking = false,
    this.available,
    this.dismissed = false,
    this.checkedOnce = false,
  });

  final bool checking;
  final UpdateRelease? available;
  final bool dismissed;
  final bool checkedOnce;

  bool get showBanner => available != null && !dismissed;

  UpdateCheckState copyWith({
    bool? checking,
    UpdateRelease? available,
    bool clearAvailable = false,
    bool? dismissed,
    bool? checkedOnce,
  }) {
    return UpdateCheckState(
      checking: checking ?? this.checking,
      available: clearAvailable ? null : (available ?? this.available),
      dismissed: dismissed ?? this.dismissed,
      checkedOnce: checkedOnce ?? this.checkedOnce,
    );
  }
}

final updateRepositoryProvider = Provider<UpdateRepository>((ref) {
  return const UpdateRepository(enableAutoCheck: true);
});

class UpdateCheckNotifier extends Notifier<UpdateCheckState> {
  @override
  UpdateCheckState build() {
    final repo = ref.watch(updateRepositoryProvider);
    if (repo.enableAutoCheck) {
      unawaited(_checkSilently(repo));
    }
    return const UpdateCheckState();
  }

  Future<UpdateRelease?> checkNow() async {
    if (state.checking) return state.available;
    state = state.copyWith(checking: true);
    final repo = ref.read(updateRepositoryProvider);
    final release = await repo.checkForUpdate();
    if (!ref.mounted) return release;
    state = state.copyWith(
      checking: false,
      available: release,
      clearAvailable: release == null,
      dismissed: false,
      checkedOnce: true,
    );
    return release;
  }

  void dismissBanner() {
    state = state.copyWith(dismissed: true);
  }

  Future<void> _checkSilently(UpdateRepository repo) async {
    final release = await repo.checkForUpdate();
    if (release != null && ref.mounted) {
      state = state.copyWith(available: release, checkedOnce: true);
    }
  }
}

final updateCheckProvider =
    NotifierProvider<UpdateCheckNotifier, UpdateCheckState>(
      UpdateCheckNotifier.new,
    );
