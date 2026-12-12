import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'channel.dart';
import 'm3u_parser.dart';

const kBundledPlaylistAsset = 'assets/playlists/channels.m3u';

class PlaylistRepository {
  PlaylistRepository({
    AssetBundle? bundle,
    this.assetPath = kBundledPlaylistAsset,
  }) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final String assetPath;

  Future<PlaylistData> load() async {
    final raw = await _bundle.loadString(assetPath);
    return Isolate.run(() => parsePlaylist(raw));
  }
}

final playlistRepositoryProvider = Provider<PlaylistRepository>((ref) {
  return PlaylistRepository();
});

class PlaylistNotifier extends AsyncNotifier<PlaylistData> {
  @override
  Future<PlaylistData> build() {
    return ref.read(playlistRepositoryProvider).load();
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(playlistRepositoryProvider).load(),
    );
  }
}

final playlistProvider = AsyncNotifierProvider<PlaylistNotifier, PlaylistData>(
  PlaylistNotifier.new,
);
