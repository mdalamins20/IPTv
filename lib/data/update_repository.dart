import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'app_version.dart';
import 'platform_bridge.dart';

export 'update_controller.dart';
export 'update_installer.dart';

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
  Future<UpdateRelease?> checkForUpdate({
    TargetPlatform? platform,
    String? androidAbi,
  }) async {
    final current = AppVersion.tryParse(currentVersion);
    if (current == null) return null;

    final targetPlatform = platform ?? defaultTargetPlatform;
    final abi =
        androidAbi ??
        (targetPlatform == TargetPlatform.android
            ? await getPrimaryAndroidAbi()
            : null);
    final ownsClient = httpClient == null;
    final client = httpClient ?? http.Client();

    try {
      final release =
          await _fetchViaApi(client, targetPlatform, abi) ??
          await _fetchViaRedirect(client, targetPlatform, abi);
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
    String? androidAbi,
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
    final assetUrl =
        _pickAssetUrl(decoded['assets'], platform, androidAbi) ?? htmlUrl;

    return UpdateRelease(
      version: version,
      tagName: tag,
      downloadUrl: assetUrl,
      releasePageUrl: htmlUrl,
      notes: notes,
    );
  }

  /// Rate-limit-free fallback: follows `/releases/latest` redirect to resolve
  /// the latest tag and constructs the direct asset download URL.
  Future<UpdateRelease?> _fetchViaRedirect(
    http.Client client,
    TargetPlatform platform,
    String? androidAbi,
  ) async {
    final request = http.Request('GET', Uri.parse(kGitHubLatestReleaseWeb))
      ..followRedirects = false
      ..headers['User-Agent'] = 'iptv-updater';
    final streamed = await client.send(request).timeout(_kUpdateTimeout);
    await streamed.stream.drain<void>();

    final location = streamed.headers['location'] ?? '';
    final tagMatch = RegExp(r'/releases/tag/([^/?#]+)').firstMatch(location);
    if (tagMatch == null) return null;

    final encodedTag = tagMatch.group(1)!;
    final tag = Uri.decodeComponent(encodedTag);
    final version = AppVersion.tryParse(tag);
    if (version == null) return null;

    final fileVer =
        '${version.major}.${version.minor}.${version.patch}.${version.build}';
    final directAsset = _directFallbackAssetName(fileVer, platform, androidAbi);
    final downloadUrl = directAsset != null
        ? 'https://github.com/$kGitHubRepo/releases/download/$encodedTag/$directAsset'
        : location;

    return UpdateRelease(
      version: version,
      tagName: tag,
      downloadUrl: downloadUrl,
      releasePageUrl: location,
    );
  }

  String? _directFallbackAssetName(
    String fileVer,
    TargetPlatform platform,
    String? androidAbi,
  ) {
    return switch (platform) {
      TargetPlatform.android => switch (androidAbi) {
        'armeabi-v7a' => 'iptv-$fileVer-android-32bit-armeabi-v7a.apk',
        'x86_64' => 'iptv-$fileVer-android-x86_64.apk',
        _ => 'iptv-$fileVer-android-64bit-arm64-v8a.apk',
      },
      TargetPlatform.iOS => 'iptv-$fileVer-ios-unsigned.ipa',
      TargetPlatform.windows => 'iptv-$fileVer-windows-x64-setup.exe',
      TargetPlatform.linux => 'iptv-$fileVer-linux-x64.deb',
      TargetPlatform.macOS => 'iptv-$fileVer-macos.dmg',
      _ => null,
    };
  }

  String? _pickAssetUrl(
    Object? rawAssets,
    TargetPlatform platform,
    String? androidAbi,
  ) {
    if (rawAssets is! List<Object?>) return null;

    final suffixes = switch (platform) {
      TargetPlatform.android => switch (androidAbi) {
        'armeabi-v7a' => const ['armeabi-v7a.apk', '32bit', '.apk'],
        'x86_64' => const ['x86_64.apk', 'arm64-v8a.apk', '.apk'],
        _ => const ['arm64-v8a.apk', '64bit', '.apk'],
      },
      TargetPlatform.iOS => const ['ios-unsigned.ipa', '.ipa'],
      TargetPlatform.windows => const [
        'windows-x64-setup.exe',
        '.exe',
        'windows-x64.zip',
        '.msix',
      ],
      TargetPlatform.linux => const [
        'linux-x64.deb',
        '.deb',
        'linux-x64.tar.gz',
        '.AppImage',
      ],
      TargetPlatform.macOS => const ['macos.dmg', '.dmg', 'macos.zip'],
      _ => const <String>[],
    };

    for (final suffix in suffixes) {
      for (final item in rawAssets) {
        if (item is! Map<String, Object?>) continue;
        final name = (item['name']?.toString() ?? '').toLowerCase();
        final url = item['browser_download_url']?.toString() ?? '';
        if (url.isNotEmpty && name.contains(suffix.toLowerCase())) {
          return url;
        }
      }
    }
    return null;
  }
}
