import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'channel.dart';
import 'm3u_parser.dart';
import 'playlist_cache.dart';
import 'playlist_sources.dart';
import 'prefs_repository.dart';

const kBundledPlaylistAsset = 'assets/playlists/channels.m3u';
const Duration _kRemoteTimeout = Duration(seconds: 8);

/// Top-level isolate helpers so closures never capture `this` (`AssetBundle`
/// or `http.Client`), which cannot cross isolate boundaries.
Future<PlaylistData> _parseInIsolate(String raw) {
  return Isolate.run(() => parsePlaylist(raw));
}

Future<({PlaylistData data, String serialized})> _mergeInIsolate(
  List<RawPlaylistSource> sources,
  String bundleTag,
) {
  return Isolate.run(() {
    final data = mergeM3uSources(sources);
    final serialized = data.channels.isEmpty
        ? ''
        : '#IPTV-BUNDLE:$bundleTag\n${serializeM3u(data.channels)}';
    return (data: data, serialized: serialized);
  });
}

class PlaylistRepository {
  PlaylistRepository({
    AssetBundle? bundle,
    this.assetPath = kBundledPlaylistAsset,
    PlaylistCache? cache,
    this.httpClient,
    this.liveSources = kLivePlaylistSources,
    this.enableLiveSync = false,
  }) : _bundle = bundle ?? rootBundle,
       _cache = cache ?? const FilePlaylistCache();

  final AssetBundle _bundle;
  final String assetPath;
  final PlaylistCache _cache;
  final http.Client? httpClient;
  final List<RemotePlaylistSource> liveSources;
  final bool enableLiveSync;

  /// Loads cached auto-updated playlist if it matches the current bundled
  /// playlist revision; otherwise loads the updated bundled asset immediately.
  Future<PlaylistData> load() async {
    final bundledRaw = await _bundle.loadString(assetPath);
    if (enableLiveSync) {
      final cached = await _cache.read();
      final expectedTag = '#IPTV-BUNDLE:${fnv1a(bundledRaw)}';
      if (cached != null && cached.startsWith(expectedTag)) {
        final parsed = await _parseInIsolate(cached);
        if (parsed.channels.isNotEmpty) return parsed;
      }
    }
    return _parseInIsolate(bundledRaw);
  }

  /// Fetches live iptv-org playlists in parallel, merges them with the bundled
  /// playlist (preserving curated channels like T Sports, Nagorik TV, and
  /// Pakistan Drama at top priority), and caches locally.
  Future<PlaylistData?> fetchLiveUpdate() async {
    if (liveSources.isEmpty) return null;
    final ownsClient = httpClient == null;
    final client = httpClient ?? http.Client();

    try {
      final fetched = await Future.wait<RawPlaylistSource?>(
        liveSources.map((src) => _fetchSource(client, src)),
      );
      final liveValid = [for (final item in fetched) ?item];
      if (liveValid.isEmpty) return null;

      final sources = <RawPlaylistSource>[];
      var bundleTag = 'none';
      try {
        final bundledRaw = await _bundle.loadString(assetPath);
        if (bundledRaw.trim().isNotEmpty) {
          bundleTag = fnv1a(bundledRaw);
          sources.add(RawPlaylistSource(raw: bundledRaw));
        }
      } catch (_) {}
      sources.addAll(liveValid);

      final result = await _mergeInIsolate(sources, bundleTag);
      if (result.data.channels.isEmpty) return null;

      await _cache.write(result.serialized);
      return result.data;
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Live playlist sync skipped: $error');
      }
      return null;
    } finally {
      if (ownsClient) client.close();
    }
  }

  Future<RawPlaylistSource?> _fetchSource(
    http.Client client,
    RemotePlaylistSource source,
  ) async {
    try {
      final response = await client
          .get(Uri.parse(source.url))
          .timeout(_kRemoteTimeout);
      if (response.statusCode != 200) return null;
      final body = utf8.decode(response.bodyBytes, allowMalformed: true);
      if (body.trim().isEmpty) return null;
      return RawPlaylistSource(raw: body, groupOverride: source.groupOverride);
    } catch (_) {
      return null;
    }
  }
}

final playlistRepositoryProvider = Provider<PlaylistRepository>((ref) {
  return PlaylistRepository(enableLiveSync: true);
});

class PlaylistSyncingNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setSyncing(bool value) => state = value;
}

final playlistSyncingProvider = NotifierProvider<PlaylistSyncingNotifier, bool>(
  PlaylistSyncingNotifier.new,
);

class PlaylistNotifier extends AsyncNotifier<PlaylistData> {
  @override
  Future<PlaylistData> build() async {
    final repo = ref.read(playlistRepositoryProvider);
    final initial = await repo.load();
    if (repo.enableLiveSync) {
      unawaited(_syncSilently(repo));
    }
    return initial;
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(playlistRepositoryProvider).load(),
    );
  }

  /// Manually refreshes from live iptv-org sources and returns true on success.
  Future<bool> refreshLive() async {
    final repo = ref.read(playlistRepositoryProvider);
    ref.read(playlistSyncingProvider.notifier).setSyncing(true);
    try {
      final updated = await repo.fetchLiveUpdate();
      if (updated == null) return false;
      state = AsyncData(updated);
      ref.read(lastPlaylistSyncProvider.notifier).setSyncedNow();
      return true;
    } finally {
      ref.read(playlistSyncingProvider.notifier).setSyncing(false);
    }
  }

  Future<void> _syncSilently(PlaylistRepository repo) async {
    final updated = await repo.fetchLiveUpdate();
    if (updated != null && ref.mounted) {
      state = AsyncData(updated);
      ref.read(lastPlaylistSyncProvider.notifier).setSyncedNow();
    }
  }
}

final playlistProvider = AsyncNotifierProvider<PlaylistNotifier, PlaylistData>(
  PlaylistNotifier.new,
);
