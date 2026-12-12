import 'dart:convert';

import 'channel.dart';

final _attrPattern = RegExp(r'([\w-]+)="([^"]*)"');

/// Deterministic 32-bit FNV-1a hash encoded as 8-character lowercase hex.
String fnv1a(String input) {
  var hash = 0x811c9dc5;
  final bytes = utf8.encode(input);
  for (final byte in bytes) {
    hash ^= byte;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}

/// Parses an M3U playlist string into a list of [Channel]s with deduplicated IDs.
List<Channel> parseM3u(String raw) {
  final source = raw.startsWith('\uFEFF') ? raw.substring(1) : raw;
  final out = <Channel>[];
  var attrs = <String, String>{};
  var title = '';
  var headers = <String, String>{};

  for (final rawLine in const LineSplitter().convert(source)) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;

    if (line.startsWith('#EXTINF')) {
      attrs = <String, String>{
        for (final match in _attrPattern.allMatches(line))
          match.group(1)!.toLowerCase(): match.group(2)!,
      };
      final comma = _findTitleComma(line);
      title = comma >= 0 ? line.substring(comma + 1).trim() : '';
    } else if (line.startsWith('#EXTVLCOPT:')) {
      final kv = line.substring(11);
      final eq = kv.indexOf('=');
      if (eq > 0) {
        final key = kv.substring(0, eq).trim().toLowerCase();
        final val = kv.substring(eq + 1).trim();
        if (key == 'http-user-agent' && val.isNotEmpty) {
          headers['User-Agent'] = val;
        } else if (key == 'http-referrer' && val.isNotEmpty) {
          headers['Referer'] = val;
        }
      }
    } else if (!line.startsWith('#')) {
      final tvgName = attrs['tvg-name']?.trim() ?? '';
      final name = title.isNotEmpty
          ? title
          : (tvgName.isNotEmpty ? tvgName : line);
      final tvgId = attrs['tvg-id']?.trim() ?? '';
      final logo = attrs['tvg-logo']?.trim() ?? '';
      final group = attrs['group-title']?.trim() ?? '';
      final parsedNumber = int.tryParse(attrs['tvg-chno']?.trim() ?? '');
      final number = (parsedNumber != null && parsedNumber > 0)
          ? parsedNumber
          : out.length + 1;
      final resolvedGroup = group.isNotEmpty ? group : 'Other';

      out.add(
        Channel(
          id: tvgId.isNotEmpty ? tvgId : fnv1a(line),
          number: number,
          name: name,
          url: line,
          logo: logo.isNotEmpty ? logo : null,
          group: resolvedGroup,
          headers: headers.isEmpty
              ? const {}
              : Map<String, String>.unmodifiable(headers),
          searchKey:
              '${name.toLowerCase()} ${resolvedGroup.toLowerCase()} $number',
        ),
      );
      attrs = <String, String>{};
      title = '';
      headers = <String, String>{};
    }
  }

  return _dedupeIds(out);
}

/// Parses raw M3U content and computes all derived indexes once.
PlaylistData parsePlaylist(String raw) {
  return PlaylistData.fromChannels(parseM3u(raw));
}

int _findTitleComma(String line) {
  var inQuotes = false;
  for (var i = 7; i < line.length; i++) {
    final code = line.codeUnitAt(i);
    if (code == 0x22) {
      inQuotes = !inQuotes;
    } else if (code == 0x2C && !inQuotes) {
      return i;
    }
  }
  return -1;
}

List<Channel> _dedupeIds(List<Channel> channels) {
  final seen = <String>{};
  final counters = <String, int>{};
  final result = List<Channel>.filled(
    channels.length,
    const Channel(id: '', number: 0, name: '', url: ''),
    growable: false,
  );

  for (var i = 0; i < channels.length; i++) {
    final channel = channels[i];
    final baseId = channel.id;
    if (seen.add(baseId)) {
      result[i] = channel;
      continue;
    }
    var suffix = (counters[baseId] ?? 1) + 1;
    var candidate = '$baseId-$suffix';
    while (!seen.add(candidate)) {
      suffix++;
      candidate = '$baseId-$suffix';
    }
    counters[baseId] = suffix;
    result[i] = channel.copyWith(id: candidate);
  }

  return result;
}
