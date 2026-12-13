import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

abstract class PlaylistCache {
  Future<String?> read();
  Future<void> write(String content);
}

class FilePlaylistCache implements PlaylistCache {
  const FilePlaylistCache();

  static const _fileName = 'cached_channels.m3u';

  Future<File?> _resolveFile() async {
    if (kIsWeb) return null;
    try {
      final dir = await getApplicationSupportDirectory();
      return File('${dir.path}${Platform.pathSeparator}$_fileName');
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> read() async {
    try {
      final file = await _resolveFile();
      if (file == null || !await file.exists()) return null;
      final content = await file.readAsString();
      return content.trim().isEmpty ? null : content;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String content) async {
    try {
      final file = await _resolveFile();
      if (file == null) return;
      await file.writeAsString(content);
    } catch (_) {}
  }
}
