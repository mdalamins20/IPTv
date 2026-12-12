import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iptv/app.dart';
import 'package:iptv/data/channel.dart';
import 'package:iptv/data/playlist_repository.dart';
import 'package:iptv/data/prefs_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _AuditPlaylistRepository extends PlaylistRepository {
  @override
  Future<PlaylistData> load() async {
    return PlaylistData.fromChannels(const [
      Channel(
        id: 'bn-1',
        number: 1,
        name: 'বাংলাদেশ টেলিভিশন',
        url: 'https://example.com/btv.m3u8',
        group: 'বাংলা',
      ),
      Channel(
        id: 'en-1',
        number: 2,
        name: 'Al Jazeera English',
        url: 'https://example.com/aje.m3u8',
        group: 'News',
      ),
    ]);
  }
}

void main() {
  group('SKILL.md §10 Final Checklist audit', () {
    test('no hardcoded Color(0x...) outside lib/core/theme/tokens.dart', () {
      final colorPattern = RegExp(r'Color\(0x[0-9A-Fa-f]+\)');
      final libDir = Directory('lib');
      final violations = <String>[];

      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final normalized = entity.path.replaceAll('\\', '/');
        if (normalized.endsWith('lib/core/theme/tokens.dart')) continue;
        final content = entity.readAsStringSync();
        if (colorPattern.hasMatch(content)) {
          violations.add(normalized);
        }
      }

      expect(
        violations,
        isEmpty,
        reason: 'Hardcoded colors found in: $violations',
      );
    });

    test('all lib Dart files remain under 300 lines', () {
      final libDir = Directory('lib');
      final oversized = <String>[];

      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final lines = entity.readAsLinesSync().length;
        if (lines > 300) {
          oversized.add('${entity.path} ($lines lines)');
        }
      }

      expect(oversized, isEmpty, reason: 'Files over 300 lines: $oversized');
    });

    for (final width in [360.0, 600.0, 1024.0, 1600.0]) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets(
          'renders cleanly at ${width.toInt()} px in ${mode.name} mode with Bengali names',
          (tester) async {
            SharedPreferences.setMockInitialValues({
              'iptv_theme_mode': mode.name,
            });
            final prefs = await SharedPreferences.getInstance();

            tester.view.physicalSize = Size(width, 900);
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  sharedPreferencesProvider.overrideWithValue(prefs),
                  playlistRepositoryProvider.overrideWithValue(
                    _AuditPlaylistRepository(),
                  ),
                ],
                child: const IptvApp(),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.text('বাংলাদেশ টেলিভিশন'), findsOneWidget);
            expect(find.text('Al Jazeera English'), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });
}
