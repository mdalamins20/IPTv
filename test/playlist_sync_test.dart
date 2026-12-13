import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:iptv/data/m3u_parser.dart';
import 'package:iptv/data/playlist_cache.dart';
import 'package:iptv/data/playlist_repository.dart';
import 'package:iptv/data/playlist_sources.dart';

class _MemoryPlaylistCache implements PlaylistCache {
  String? stored;

  @override
  Future<String?> read() async => stored;

  @override
  Future<void> write(String content) async => stored = content;
}

class _FakeAssetBundle extends CachingAssetBundle {
  _FakeAssetBundle(this.content);

  final String content;

  @override
  Future<ByteData> load(String key) async {
    final bytes = Uint8List.fromList(utf8.encode(content));
    return ByteData.view(bytes.buffer);
  }
}

void main() {
  group('Multi-source M3U merge & live auto-update', () {
    test('merges sources in priority order, deduplicates URLs, and normalizes groups', () {
      const bd = '''
#EXTM3U
#EXTINF:-1 tvg-id="btv.bd" group-title="General",BTV
https://example.com/btv.m3u8
''';
      const ben = '''
#EXTM3U
#EXTINF:-1 tvg-id="btv.bd" group-title="General",BTV Duplicate
https://example.com/btv.m3u8
#EXTINF:-1 tvg-id="abp.in" group-title="News",ABP Ananda
#EXTVLCOPT:http-user-agent=CustomUA
https://example.com/abp.m3u8
''';
      const india = '''
#EXTM3U
#EXTINF:-1 tvg-id="kids.in" group-title="Animation;Kids",Kids TV
https://example.com/kids.m3u8
#EXTINF:-1 tvg-id="undef.in" group-title="Undefined",Mystery TV
https://example.com/mystery.m3u8
''';

      final data = mergeM3uSources(const [
        RawPlaylistSource(raw: bd, groupOverride: 'Bangladesh'),
        RawPlaylistSource(raw: ben, groupOverride: 'Bengali'),
        RawPlaylistSource(raw: india),
      ]);

      expect(data.channels, hasLength(4));
      expect(data.channels[0].group, 'Bangladesh');
      expect(data.channels[0].name, 'BTV');
      expect(data.channels[1].group, 'Bengali');
      expect(data.channels[1].headers['User-Agent'], 'CustomUA');
      expect(data.channels[2].group, 'Animation');
      expect(data.channels[3].group, 'Other');

      // Round-trip serialization preserves headers, logos, and groups.
      final serialized = serializeM3u(data.channels);
      final reparsed = parseM3u(serialized);
      expect(reparsed, hasLength(4));
      expect(reparsed[1].headers['User-Agent'], 'CustomUA');
      expect(reparsed[0].group, 'Bangladesh');
    });

    test('fetches live iptv-org sources, caches result, and loads cache offline', () async {
      final cache = _MemoryPlaylistCache();
      final client = MockClient((request) async {
        final url = request.url.toString();
        if (url.endsWith('bd.m3u')) {
          return http.Response(
            '#EXTM3U\n#EXTINF:-1 tvg-id="ntv.bd" group-title="General",NTV Live\nhttps://live.test/ntv.m3u8\n',
            200,
          );
        }
        if (url.endsWith('ben.m3u')) {
          return http.Response(
            '#EXTM3U\n#EXTINF:-1 tvg-id="abp.in" group-title="News",ABP Ananda\nhttps://live.test/abp.m3u8\n',
            200,
          );
        }
        // Simulate partial failure on India URL.
        return http.Response('Server Error', 500);
      });

      const bundled =
          '#EXTM3U\n#EXTINF:-1 tvg-id="bundled" group-title="Bangladesh",Bundled TV\nhttps://bundled.test/1.m3u8\n';
      final repo = PlaylistRepository(
        bundle: _FakeAssetBundle(bundled),
        cache: cache,
        httpClient: client,
        enableLiveSync: true,
      );

      // Before any sync, loads bundled playlist instantly.
      final initial = await repo.load();
      expect(initial.channels.first.name, 'Bundled TV');

      // Live update keeps curated bundled channels first and merges new live feeds.
      final updated = await repo.fetchLiveUpdate();
      expect(updated, isNotNull);
      expect(updated!.channels, hasLength(3));
      expect(updated.channels[0].name, 'Bundled TV');
      expect(updated.channels[1].group, 'Bangladesh');
      expect(updated.channels[1].name, 'NTV Live');
      expect(updated.channels[2].group, 'Bengali');
      expect(cache.stored, isNotNull);

      // Subsequent cold load reads cached merged playlist immediately.
      final fromCache = await repo.load();
      expect(fromCache.channels, hasLength(3));
      expect(fromCache.channels[0].name, 'Bundled TV');
      expect(fromCache.channels[1].name, 'NTV Live');
    });

    test('bundled Bangladesh-Pakistan-India channels.m3u loads 950+ unique channels', () {
      final raw = File('assets/playlists/channels.m3u').readAsStringSync();
      final playlist = parsePlaylist(raw);
      expect(playlist.channels.length, greaterThan(950));
      final groupNames = playlist.groups.map((g) => g.name).toSet();
      expect(
        groupNames,
        containsAll([
          'Sports',
          'Bangladesh',
          'Bengali',
          'Pakistan Drama',
          'Pakistan',
          'Hindi',
        ]),
      );
      final tsports = playlist.channels.firstWhere(
        (c) => c.name == 'T Sports (Official)',
      );
      expect(tsports.headers['Origin'], 'https://live.tsports.com');
      expect(tsports.headers['Referer'], 'https://live.tsports.com/');
      expect(
        playlist.channels.any((c) => c.name.startsWith('Nagorik TV')),
        isTrue,
      );
    });
  });
}
