import 'dart:convert';

import 'channel.dart';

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
  final startOffset = raw.startsWith('\uFEFF') ? 1 : 0;
  final len = raw.length;
  final out = <Channel>[];

  var tvgId = '';
  var tvgName = '';
  var tvgLogo = '';
  var tvgChno = '';
  var groupTitle = '';
  var title = '';
  Map<String, String>? headers;

  var pos = startOffset;
  while (pos < len) {
    var nl = raw.indexOf('\n', pos);
    if (nl < 0) nl = len;

    var lineEnd = nl;
    if (lineEnd > pos && raw.codeUnitAt(lineEnd - 1) == 0x0D) {
      lineEnd--;
    }

    var lineStart = pos;
    while (lineStart < lineEnd && raw.codeUnitAt(lineStart) <= 0x20) {
      lineStart++;
    }
    while (lineEnd > lineStart && raw.codeUnitAt(lineEnd - 1) <= 0x20) {
      lineEnd--;
    }
    pos = nl + 1;

    if (lineStart >= lineEnd) continue;

    final firstCode = raw.codeUnitAt(lineStart);
    if (firstCode == 0x23) {
      // '#' directive
      if (raw.startsWith('#EXTINF', lineStart)) {
        tvgId = '';
        tvgName = '';
        tvgLogo = '';
        tvgChno = '';
        groupTitle = '';
        title = '';

        var i = lineStart + 7;
        var commaIndex = -1;
        while (i < lineEnd) {
          final c = raw.codeUnitAt(i);
          if (c == 0x2C) {
            commaIndex = i;
            break;
          }
          if (c == 0x20 || c == 0x09) {
            i++;
            continue;
          }
          // Parse key="value" attribute if present.
          final keyStart = i;
          while (i < lineEnd) {
            final kc = raw.codeUnitAt(i);
            if (kc == 0x3D || kc == 0x20 || kc == 0x2C) break;
            i++;
          }
          if (i < lineEnd && raw.codeUnitAt(i) == 0x3D) {
            final keyEnd = i;
            i++; // skip '='
            if (i < lineEnd && raw.codeUnitAt(i) == 0x22) {
              i++; // skip opening '"'
              final valStart = i;
              while (i < lineEnd && raw.codeUnitAt(i) != 0x22) {
                i++;
              }
              final valEnd = i;
              if (i < lineEnd) i++; // skip closing '"'

              final keyLen = keyEnd - keyStart;
              if (keyLen >= 6 && keyLen <= 11) {
                final key = raw.substring(keyStart, keyEnd).toLowerCase();
                if (key == 'tvg-id') {
                  tvgId = raw.substring(valStart, valEnd).trim();
                } else if (key == 'tvg-name') {
                  tvgName = raw.substring(valStart, valEnd).trim();
                } else if (key == 'tvg-logo') {
                  tvgLogo = raw.substring(valStart, valEnd).trim();
                } else if (key == 'tvg-chno') {
                  tvgChno = raw.substring(valStart, valEnd).trim();
                } else if (key == 'group-title') {
                  groupTitle = raw.substring(valStart, valEnd).trim();
                }
              }
            }
          } else if (i < lineEnd && raw.codeUnitAt(i) == 0x2C) {
            commaIndex = i;
            break;
          } else {
            i++;
          }
        }
        if (commaIndex >= 0 && commaIndex + 1 < lineEnd) {
          title = raw.substring(commaIndex + 1, lineEnd).trim();
        }
      } else if (raw.startsWith('#EXTVLCOPT:', lineStart)) {
        final kvStart = lineStart + 11;
        final eq = raw.indexOf('=', kvStart);
        if (eq > kvStart && eq < lineEnd) {
          final key = raw.substring(kvStart, eq).trim().toLowerCase();
          final val = raw.substring(eq + 1, lineEnd).trim();
          if (val.isNotEmpty) {
            if (key == 'http-user-agent') {
              (headers ??= <String, String>{})['User-Agent'] = val;
            } else if (key == 'http-referrer') {
              (headers ??= <String, String>{})['Referer'] = val;
            } else if (key == 'http-origin') {
              (headers ??= <String, String>{})['Origin'] = val;
            }
          }
        }
      }
      continue;
    }

    final rawUrl = raw.substring(lineStart, lineEnd);
    var url = rawUrl;
    final pipe = rawUrl.indexOf('|');
    if (pipe > 0) {
      url = rawUrl.substring(0, pipe).trim();
      final paramPart = rawUrl.substring(pipe + 1);
      for (final pair in paramPart.split('&')) {
        final eq = pair.indexOf('=');
        if (eq <= 0) continue;
        final k = pair.substring(0, eq).trim().toLowerCase();
        final v = pair.substring(eq + 1).trim();
        if (v.isEmpty) continue;
        if (k == 'user-agent') {
          (headers ??= <String, String>{})['User-Agent'] = v;
        } else if (k == 'referer' || k == 'referrer') {
          (headers ??= <String, String>{})['Referer'] = v;
        } else if (k == 'origin') {
          (headers ??= <String, String>{})['Origin'] = v;
        }
      }
    }
    final name = title.isNotEmpty
        ? title
        : (tvgName.isNotEmpty ? tvgName : url);
    final parsedNumber = tvgChno.isNotEmpty ? int.tryParse(tvgChno) : null;
    final number = (parsedNumber != null && parsedNumber > 0)
        ? parsedNumber
        : out.length + 1;
    final resolvedGroup = groupTitle.isNotEmpty ? groupTitle : 'Other';

    out.add(
      Channel(
        id: tvgId.isNotEmpty ? tvgId : fnv1a(url),
        number: number,
        name: name,
        url: url,
        logo: tvgLogo.isNotEmpty ? tvgLogo : null,
        group: resolvedGroup,
        headers: headers == null
            ? const {}
            : Map<String, String>.unmodifiable(headers),
        searchKey:
            '${name.toLowerCase()} ${resolvedGroup.toLowerCase()} $number',
      ),
    );

    tvgId = '';
    tvgName = '';
    tvgLogo = '';
    tvgChno = '';
    groupTitle = '';
    title = '';
    headers = null;
  }

  return _dedupeIds(out);
}

/// Parses raw M3U content and computes all derived indexes once.
PlaylistData parsePlaylist(String raw) {
  return PlaylistData.fromChannels(parseM3u(raw));
}

List<Channel> _dedupeIds(List<Channel> channels) {
  final seen = <String>{};
  final counters = <String, int>{};
  var hasDupes = false;

  for (var i = 0; i < channels.length; i++) {
    if (!seen.add(channels[i].id)) {
      hasDupes = true;
      break;
    }
  }
  if (!hasDupes) return channels;

  seen.clear();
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
