import 'channel.dart';
import 'm3u_parser.dart';

class RemotePlaylistSource {
  const RemotePlaylistSource({required this.url, this.groupOverride});

  final String url;
  final String? groupOverride;
}

/// Official open-source iptv-org live playlists for automatic background sync.
const kLivePlaylistSources = <RemotePlaylistSource>[
  RemotePlaylistSource(
    url: 'https://iptv-org.github.io/iptv/countries/bd.m3u',
    groupOverride: 'Bangladesh',
  ),
  RemotePlaylistSource(
    url: 'https://iptv-org.github.io/iptv/languages/ben.m3u',
    groupOverride: 'Bengali',
  ),
  RemotePlaylistSource(
    url: 'https://iptv-org.github.io/iptv/countries/pk.m3u',
    groupOverride: 'Pakistan',
  ),
  RemotePlaylistSource(url: 'https://iptv-org.github.io/iptv/countries/in.m3u'),
];

class RawPlaylistSource {
  const RawPlaylistSource({required this.raw, this.groupOverride});

  final String raw;
  final String? groupOverride;
}

/// Merges multiple M3U sources in priority order, deduplicating by stream URL,
/// normalizing group labels, and re-indexing channel numbers sequentially.
PlaylistData mergeM3uSources(List<RawPlaylistSource> sources) {
  final seenUrls = <String>{};
  final seenIds = <String>{};
  final idCounters = <String, int>{};
  final merged = <Channel>[];

  for (final source in sources) {
    final parsed = parseM3u(source.raw);
    for (final channel in parsed) {
      final urlKey = channel.url.toLowerCase();
      if (!seenUrls.add(urlKey)) continue;

      final group = source.groupOverride ?? _normalizeGroup(channel.group);
      final uniqueId = _uniqueId(channel.id, seenIds, idCounters);
      final number = merged.length + 1;

      merged.add(
        Channel(
          id: uniqueId,
          number: number,
          name: channel.name,
          url: channel.url,
          logo: channel.logo,
          group: group,
          headers: channel.headers,
          searchKey:
              '${channel.name.toLowerCase()} ${group.toLowerCase()} $number',
        ),
      );
    }
  }

  return PlaylistData.fromChannels(merged);
}

/// Serializes merged channels back to standard M3U format for local caching.
String serializeM3u(List<Channel> channels) {
  final buffer = StringBuffer('#EXTM3U\n');
  for (final ch in channels) {
    buffer.write('#EXTINF:-1 tvg-id="${_escapeAttr(ch.id)}"');
    buffer.write(' tvg-chno="${ch.number}"');
    if (ch.logo != null && ch.logo!.isNotEmpty) {
      buffer.write(' tvg-logo="${_escapeAttr(ch.logo!)}"');
    }
    buffer.write(' group-title="${_escapeAttr(ch.group)}"');
    buffer.writeln(',${ch.name}');
    final ua = ch.headers['User-Agent'];
    if (ua != null && ua.isNotEmpty) {
      buffer.writeln('#EXTVLCOPT:http-user-agent=$ua');
    }
    final referer = ch.headers['Referer'];
    if (referer != null && referer.isNotEmpty) {
      buffer.writeln('#EXTVLCOPT:http-referrer=$referer');
    }
    final origin = ch.headers['Origin'];
    if (origin != null && origin.isNotEmpty) {
      buffer.writeln('#EXTVLCOPT:http-origin=$origin');
    }
    buffer.writeln(ch.url);
  }
  return buffer.toString();
}

String _normalizeGroup(String raw) {
  var group = raw.trim();
  final semi = group.indexOf(';');
  if (semi >= 0) {
    group = group.substring(0, semi).trim();
  }
  if (group.isEmpty || group.toLowerCase() == 'undefined') {
    return 'Other';
  }
  return group;
}

String _uniqueId(
  String baseId,
  Set<String> seenIds,
  Map<String, int> counters,
) {
  if (seenIds.add(baseId)) return baseId;
  var suffix = (counters[baseId] ?? 1) + 1;
  var candidate = '$baseId-$suffix';
  while (!seenIds.add(candidate)) {
    suffix++;
    candidate = '$baseId-$suffix';
  }
  counters[baseId] = suffix;
  return candidate;
}

String _escapeAttr(String value) => value.replaceAll('"', '');
