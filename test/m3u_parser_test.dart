import 'dart:io';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:iptv/data/m3u_parser.dart';

void main() {
  group('parseM3u', () {
    test('parses basic entry with all attributes', () {
      const m3u = '''
#EXTM3U
#EXTINF:-1 tvg-id="btv.bd" tvg-chno="12" tvg-name="BTV" tvg-logo="https://example.com/btv.png" group-title="News",Bangladesh Television
https://example.com/live/btv.m3u8
''';
      final channels = parseM3u(m3u);
      expect(channels, hasLength(1));
      final ch = channels.first;
      expect(ch.id, 'btv.bd');
      expect(ch.number, 12);
      expect(ch.name, 'Bangladesh Television');
      expect(ch.url, 'https://example.com/live/btv.m3u8');
      expect(ch.logo, 'https://example.com/btv.png');
      expect(ch.group, 'News');
      expect(ch.headers, isEmpty);
    });

    test('handles missing logo and missing group', () {
      const m3u = '''
#EXTM3U
#EXTINF:-1 tvg-id="ch1",Plain Channel
http://example.com/plain.m3u8
''';
      final channels = parseM3u(m3u);
      expect(channels, hasLength(1));
      expect(channels.first.logo, isNull);
      expect(channels.first.group, 'Other');
      expect(channels.first.number, 1);
    });

    test('parses EXTVLCOPT headers and resets between entries', () {
      const m3u = '''
#EXTM3U
#EXTINF:-1 tvg-id="ua1" group-title="Sports",Sports One
#EXTVLCOPT:http-user-agent=Mozilla/5.0 (Custom)
#EXTVLCOPT:http-referrer=https://ref.example.com/
http://example.com/sports.m3u8
#EXTINF:-1 tvg-id="ua2" group-title="Sports",Sports Two
http://example.com/sports2.m3u8
''';
      final channels = parseM3u(m3u);
      expect(channels, hasLength(2));
      expect(channels[0].headers, {
        'User-Agent': 'Mozilla/5.0 (Custom)',
        'Referer': 'https://ref.example.com/',
      });
      expect(channels[1].headers, isEmpty);
    });

    test('parses http-origin and pipe-delimited URL headers', () {
      const m3u = '''
#EXTM3U
#EXTINF:-1 tvg-id="ts1" group-title="Sports",T Sports (Official)
#EXTVLCOPT:http-user-agent=PlayerUA/1.0
#EXTVLCOPT:http-referrer=https://live.tsports.com/
#EXTVLCOPT:http-origin=https://live.tsports.com
https://live.tsports.com/live/playlist.m3u8
#EXTINF:-1 tvg-id="ts2" group-title="Sports",T Sports Pipe
https://live.tsports.com/live/alt.m3u8|Origin=https://live.tsports.com&referer=https://live.tsports.com/&user-agent=PipeUA/2.0
''';
      final channels = parseM3u(m3u);
      expect(channels, hasLength(2));
      expect(channels[0].headers, {
        'User-Agent': 'PlayerUA/1.0',
        'Referer': 'https://live.tsports.com/',
        'Origin': 'https://live.tsports.com',
      });
      expect(channels[1].url, 'https://live.tsports.com/live/alt.m3u8');
      expect(channels[1].headers, {
        'Origin': 'https://live.tsports.com',
        'Referer': 'https://live.tsports.com/',
        'User-Agent': 'PipeUA/2.0',
      });
    });

    test('handles CRLF, blank lines, and unknown hash directives', () {
      const m3u =
          '#EXTM3U\r\n'
          '\r\n'
          '#EXTGRP:Ignored\r\n'
          '#KODIPROP:inputstream=adaptive\r\n'
          '#EXTINF:-1 group-title="Docs",Science TV\r\n'
          '\r\n'
          'https://example.com/science.m3u8\r\n';
      final channels = parseM3u(m3u);
      expect(channels, hasLength(1));
      expect(channels.first.name, 'Science TV');
      expect(channels.first.group, 'Docs');
      expect(channels.first.id, fnv1a('https://example.com/science.m3u8'));
      expect(channels.first.id, hasLength(8));
    });

    test('handles UTF-8 BOM at start of file', () {
      const m3u =
          '\uFEFF#EXTM3U\n'
          '#EXTINF:-1 tvg-id="bom1" group-title="News",BOM News\n'
          'https://example.com/bom.m3u8\n';
      final channels = parseM3u(m3u);
      expect(channels, hasLength(1));
      expect(channels.first.id, 'bom1');
      expect(channels.first.name, 'BOM News');
    });

    test('deduplicates duplicate tvg-id values without collisions', () {
      const m3u = '''
#EXTM3U
#EXTINF:-1 tvg-id="dup",First
https://example.com/1.m3u8
#EXTINF:-1 tvg-id="dup",Second
https://example.com/2.m3u8
#EXTINF:-1 tvg-id="dup-2",Explicit Second
https://example.com/3.m3u8
#EXTINF:-1 tvg-id="dup",Third
https://example.com/4.m3u8
''';
      final channels = parseM3u(m3u);
      expect(channels.map((c) => c.id).toList(), [
        'dup',
        'dup-2',
        'dup-2-2',
        'dup-3',
      ]);
      expect(channels.map((c) => c.id).toSet(), hasLength(4));
    });

    test('preserves Bengali and Unicode names and builds derived indexes', () {
      const m3u = '''
#EXTM3U
#EXTINF:-1 tvg-id="bn1" tvg-chno="101" group-title="বাংলা",বাংলাদেশ টেলিভিশন
https://example.com/btv.m3u8
#EXTINF:-1 tvg-id="bn2" tvg-chno="102" group-title="বাংলা",সময় সংবাদ
https://example.com/somoy.m3u8
#EXTINF:-1 tvg-id="en1" group-title="News",World News
https://example.com/world.m3u8
''';
      final playlist = parsePlaylist(m3u);
      expect(playlist.channels, hasLength(3));
      expect(playlist.channels[0].name, 'বাংলাদেশ টেলিভিশন');
      expect(playlist.channels[1].name, 'সময় সংবাদ');
      expect(playlist.groups.map((g) => '${g.name}:${g.count}').toList(), [
        'বাংলা:2',
        'News:1',
      ]);
      expect(playlist.byId['bn1']?.name, 'বাংলাদেশ টেলিভিশন');
      expect(playlist.byNumber[102]?.id, 'bn2');
      expect(playlist.searchKeys[0], contains('বাংলাদেশ টেলিভিশন'));
      expect(playlist.searchKeys[2], contains('world news'));
    });

    test('parses 10,000 entries under 300 ms in an isolate', () async {
      final buffer = StringBuffer('#EXTM3U\n');
      for (var i = 1; i <= 10000; i++) {
        buffer.writeln(
          '#EXTINF:-1 tvg-id="ch-$i" tvg-chno="$i" '
          'tvg-logo="https://example.com/logos/$i.png" '
          'group-title="Group ${i % 20}",Channel $i Live',
        );
        buffer.writeln('https://example.com/streams/$i/index.m3u8');
      }
      final raw = buffer.toString();

      // Warm up isolate JIT before timing.
      await Isolate.run(
        () => parsePlaylist('#EXTM3U\n#EXTINF:-1,Warm\nhttps://a.test/1.m3u8'),
      );

      final result = await Isolate.run(() {
        final sw = Stopwatch()..start();
        final playlist = parsePlaylist(raw);
        sw.stop();
        return (playlist: playlist, elapsedMs: sw.elapsedMilliseconds);
      });

      expect(result.playlist.channels, hasLength(10000));
      expect(result.playlist.groups, hasLength(20));
      expect(result.playlist.byId, hasLength(10000));
      expect(result.elapsedMs, lessThan(300));
    });

    test('bundled assets/playlists/channels.m3u parses cleanly', () {
      final raw = File('assets/playlists/channels.m3u').readAsStringSync();
      final playlist = parsePlaylist(raw);
      expect(playlist.channels, isNotEmpty);
      expect(playlist.groups, isNotEmpty);
      for (final ch in playlist.channels) {
        expect(ch.id, isNotEmpty);
        expect(ch.name, isNotEmpty);
        expect(ch.url, startsWith('http'));
      }
    });
  });
}
